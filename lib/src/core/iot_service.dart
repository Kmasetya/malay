import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lomba/src/models/iot_data_model.dart';
import 'package:lomba/src/models/health_record_model.dart';
import 'package:lomba/src/core/database_helper.dart';
import 'package:lomba/src/core/supabase_service.dart';
import 'package:wifi_iot/wifi_iot.dart';
import 'package:permission_handler/permission_handler.dart';

/// Service untuk komunikasi dengan ESP32 Health Monitor via HTTP API.
///
/// ESP32 bekerja sebagai Access Point (AP) dengan SSID: HealthMonitor_ESP
/// Default IP di mode AP: 192.168.4.1
///
/// Endpoints:
/// - GET  /data          → Ambil data sensor terakhir
/// - GET  /status        → Cek status perangkat & sensor
/// - POST /measure/heart → Mulai pengukuran HR + SpO2
/// - POST /measure/grip_l → Mulai pengukuran handgrip kiri
/// - POST /measure/grip_r → Mulai pengukuran handgrip kanan
/// - POST /measure/bp    → Mulai pengukuran blood pressure
/// - POST /measure/all   → Mulai semua pengukuran
class IoTService extends ChangeNotifier {
  static const String _prefKeyDeviceIp = 'iot_device_ip';
  static const String _prefKeySSID = 'iot_device_ssid';
  static const String defaultESP32Ip = '192.168.4.1';
  static const String defaultSSIDPrefix = 'HealthMonitor_ESP';
  static const Duration _timeout = Duration(seconds: 5);
  static const Duration _refreshInterval = Duration(seconds: 5);

  String? _deviceIp;
  String? _connectedSSID;
  SensorData _sensorData = SensorData.empty();
  DeviceStatus _deviceStatus = DeviceStatus.disconnected();
  bool _isConnected = false;
  bool _isMeasuring = false;
  String _measuringType = '';
  String _lastGripTarget = ''; // 'l' or 'r'
  Timer? _refreshTimer;

  // WiFi scanning state
  bool _isScanning = false;
  List<WifiNetwork> _availableNetworks = [];

  // ===== Getters =====
  String? get deviceIp => _deviceIp;
  String? get connectedSSID => _connectedSSID;
  SensorData get sensorData => _sensorData;
  DeviceStatus get deviceStatus => _deviceStatus;
  bool get isConnected => _isConnected;
  bool get isMeasuring => _isMeasuring;
  String get measuringType => _measuringType;
  bool get isScanning => _isScanning;
  List<WifiNetwork> get availableNetworks => _availableNetworks;

  // ===== Singleton =====
  static IoTService? _instance;
  static IoTService get instance {
    _instance ??= IoTService._();
    return _instance!;
  }

  IoTService._();

  /// Inisialisasi: load IP dari SharedPreferences, test koneksi,
  /// dan jika belum terhubung, otomatis scan & connect ke ESP32.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _deviceIp = prefs.getString(_prefKeyDeviceIp);
    _connectedSSID = prefs.getString(_prefKeySSID);

    if (_deviceIp != null && _deviceIp!.isNotEmpty) {
      // Test koneksi ke IP yang tersimpan
      await refreshData();
      if (_isConnected) {
        _startAutoRefresh();
      }
    }
  }

  // ==================== WiFi Scanning & Connection ====================

  /// Request permission lokasi (dibutuhkan untuk WiFi scan di Android)
  Future<bool> requestLocationPermission() async {
    if (kIsWeb) return false;

    final status = await Permission.location.request();
    return status.isGranted;
  }

  /// Scan WiFi networks, filter yang mengandung StrokeSense
  Future<List<WifiNetwork>> scanForESP32() async {
    if (kIsWeb) return [];

    _isScanning = true;
    notifyListeners();

    try {
      // Request permission dulu
      final hasPermission = await requestLocationPermission();
      if (!hasPermission) {
        _isScanning = false;
        notifyListeners();
        return [];
      }

      // Scan WiFi
      final networks = await WiFiForIoTPlugin.loadWifiList();

      // Filter hanya SSID yang mengandung StrokeSense
      _availableNetworks = networks
          .where(
            (n) =>
                n.ssid != null &&
                n.ssid!.toLowerCase().contains(defaultSSIDPrefix.toLowerCase()),
          )
          .toList();

      _isScanning = false;
      notifyListeners();
      return _availableNetworks;
    } catch (e) {
      debugPrint('IoTService: WiFi scan failed: $e');
      _isScanning = false;
      notifyListeners();
      return [];
    }
  }

  /// Connect ke WiFi AP ESP32
  /// [ssid] SSID dari ESP32 (misalnya StrokeSense_ESP32)
  /// [password] Password WiFi ESP32 (kosong jika open network)
  Future<bool> connectToESP32AP({
    required String ssid,
    String password = '',
    bool isWEP = false,
  }) async {
    if (kIsWeb) return false;

    try {
      // Disconnect dari WiFi lama dulu jika perlu
      // Connect ke AP ESP32
      final connected = await WiFiForIoTPlugin.connect(
        ssid,
        password: password,
        joinOnce: false,
        security: password.isEmpty
            ? NetworkSecurity.NONE
            : (isWEP ? NetworkSecurity.WEP : NetworkSecurity.WPA),
        withInternet: false, // ESP32 AP tidak punya internet
      );

      if (connected) {
        // Pada mode AP, IP ESP32 selalu 192.168.4.1
        _connectedSSID = ssid;
        _deviceIp = defaultESP32Ip;

        // Simpan ke SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefKeyDeviceIp, _deviceIp!);
        await prefs.setString(_prefKeySSID, ssid);

        // Force traffic ke WiFi (bukan mobile data)
        if (Platform.isAndroid) {
          await WiFiForIoTPlugin.forceWifiUsage(true);
        }

        // Test koneksi
        await refreshData();
        _startAutoRefresh();

        notifyListeners();
        return _isConnected;
      }
    } catch (e) {
      debugPrint('IoTService: Failed to connect to ESP32 AP: $e');
    }

    notifyListeners();
    return false;
  }

  /// Auto connect — scan lalu connect ke ESP32 pertama yang ditemukan
  Future<bool> autoConnect() async {
    final networks = await scanForESP32();
    if (networks.isEmpty) return false;

    // Ambil SSID pertama yang cocok
    final ssid = networks.first.ssid ?? '';
    if (ssid.isEmpty) return false;

    return connectToESP32AP(ssid: ssid);
  }

  // ==================== IP-based Connection (Manual Fallback) ====================

  /// Set IP perangkat ESP32 secara manual
  Future<void> setDeviceIp(String ip) async {
    _deviceIp = ip.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyDeviceIp, _deviceIp!);

    // Reset data lama
    _sensorData = SensorData.empty();
    _deviceStatus = DeviceStatus.disconnected();
    _isConnected = false;
    notifyListeners();

    // Test koneksi baru
    await refreshData();
    _startAutoRefresh();
  }

  /// Hapus koneksi perangkat
  Future<void> disconnectDevice() async {
    _stopAutoRefresh();

    // Disconnect dari WiFi AP ESP32 jika terhubung
    if (!kIsWeb && _connectedSSID != null) {
      try {
        if (Platform.isAndroid) {
          await WiFiForIoTPlugin.forceWifiUsage(false);
        }
        await WiFiForIoTPlugin.disconnect();
      } catch (e) {
        debugPrint('IoTService: WiFi disconnect error: $e');
      }
    }

    _deviceIp = null;
    _connectedSSID = null;
    _sensorData = SensorData.empty();
    _deviceStatus = DeviceStatus.disconnected();
    _isConnected = false;
    _isMeasuring = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKeyDeviceIp);
    await prefs.remove(_prefKeySSID);

    notifyListeners();
  }

  // ==================== Data Fetching ====================

  /// Refresh data sensor dan status perangkat
  Future<void> refreshData() async {
    if (_deviceIp == null || _deviceIp!.isEmpty) return;

    await Future.wait([_fetchSensorData(), _fetchDeviceStatus()]);
  }

  /// Ambil data sensor dari ESP32 (GET /data)
  Future<void> _fetchSensorData() async {
    try {
      final uri = Uri.parse('http://$_deviceIp/data');
      final response = await http.get(uri).timeout(_timeout);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;

        // Handle mapping for 'grip' field more aggressively
        // Jika ada field 'grip' umum, gunakan untuk target yang sedang aktif
        if (json.containsKey('grip')) {
          final val = json['grip'];
          if (_lastGripTarget == 'l') {
            json['grip_l'] = val;
          } else if (_lastGripTarget == 'r') {
            json['grip_r'] = val;
          }
        }

        final newData = SensorData.fromJson(json);
        _sensorData = _sensorData.copyWith(
          spo2: newData.spo2,
          heartRate: newData.heartRate,
          bpSystolic: newData.bpSystolic,
          bpDiastolic: newData.bpDiastolic,
          gripLeft: newData.gripLeft,
          gripRight: newData.gripRight,
          battery: newData.battery,
        );
        _isConnected = true;
      } else {
        _isConnected = false;
      }
    } on SocketException {
      // Perangkat tidak terjangkau — kondisi normal saat belum terhubung
      _isConnected = false;
    } catch (e) {
      // Error tidak terduga
      _isConnected = false;
    }
    notifyListeners();
  }

  /// Ambil status perangkat dari ESP32 (GET /status)
  Future<void> _fetchDeviceStatus() async {
    try {
      final uri = Uri.parse('http://$_deviceIp/status');
      final response = await http.get(uri).timeout(_timeout);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        _deviceStatus = DeviceStatus.fromJson(json);
        _isConnected = true;
      } else {
        _deviceStatus = DeviceStatus.disconnected();
        _isConnected = false;
      }
    } on SocketException {
      // Perangkat tidak terjangkau — kondisi normal saat belum terhubung
      _deviceStatus = DeviceStatus.disconnected();
      _isConnected = false;
    } catch (e) {
      // Error tidak terduga
      _deviceStatus = DeviceStatus.disconnected();
      _isConnected = false;
    }
    notifyListeners();
  }

  /// Test koneksi ke ESP32 — return true jika berhasil
  Future<bool> testConnection(String ip) async {
    try {
      final uri = Uri.parse('http://${ip.trim()}/status');
      final response = await http.get(uri).timeout(_timeout);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // ==================== Measurement ====================

  /// Kirim pilihan gender ke ESP32 sebelum pengukuran grip
  /// [gender] = 1 (Male), 2 (Female)
  Future<void> setGender(int gender) async {
    if (_deviceIp == null || _deviceIp!.isEmpty) return;
    try {
      final uri = Uri.parse('http://$_deviceIp/set_gender');
      await http.post(
        uri,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: 'gender=$gender',
      ).timeout(_timeout);
    } catch (_) {}
  }

  /// Trigger pengukuran pada ESP32
  /// [type] bisa: 'heart', 'grip_l', 'grip_r', 'bp', 'all'
  /// [gender] opsional: 1=Male, 2=Female (untuk grip)
  Future<bool> triggerMeasurement(String type, {int? gender}) async {
    if (_deviceIp == null || _deviceIp!.isEmpty) return false;
    if (_isMeasuring) return false;

    // Kirim gender ke ESP32 jika ini pengukuran grip
    if (gender != null && (type.startsWith('grip') || type == 'all')) {
      await setGender(gender);
    }

    // ALL SCAN: jalankan satu per satu secara berurutan
    if (type == 'all') {
      return _triggerAllSequential(gender: gender);
    }

    return _triggerSingleMeasurement(type);
  }

  /// All Scan: jalankan heart → bp → grip_l → grip_r secara berurutan
  Future<bool> _triggerAllSequential({int? gender}) async {
    _isMeasuring = true;
    _measuringType = 'all';
    notifyListeners();

    final sequence = ['heart', 'bp', 'grip_l', 'grip_r'];
    bool anySuccess = false;

    for (final step in sequence) {
      _measuringType = 'all ($step)';
      notifyListeners();

      // Kirim gender sebelum pengukuran grip
      if (gender != null && step.startsWith('grip')) {
        await setGender(gender);
      }

      final success = await _triggerSingleMeasurement(step, isPartOfAll: true);
      if (success) anySuccess = true;

      // Jeda 2 detik antar pengukuran agar alat siap
      if (step != sequence.last) {
        await Future.delayed(const Duration(seconds: 2));
      }
    }

    _isMeasuring = false;
    _measuringType = '';
    notifyListeners();
    return anySuccess;
  }

  /// Trigger satu pengukuran individual
  Future<bool> _triggerSingleMeasurement(
    String type, {
    bool isPartOfAll = false,
  }) async {
    if (!isPartOfAll) {
      _isMeasuring = true;
      _measuringType = type;
      notifyListeners();
    }

    try {
      final uri = Uri.parse('http://$_deviceIp/measure/$type');
      var response = await http.post(uri).timeout(const Duration(seconds: 60));

      // Fallback: If grip_l/grip_r fails with 404, try generic 'grip'
      if (response.statusCode == 404 && type.startsWith('grip_')) {
        final fallbackUri = Uri.parse('http://$_deviceIp/measure/grip');
        response = await http
            .post(fallbackUri)
            .timeout(const Duration(seconds: 60));
      }

      if (response.statusCode == 200) {
        // Simpan nilai lama untuk perbandingan
        final double? oldVal = (type == 'grip_l')
            ? _sensorData.gripLeft
            : (type == 'grip_r')
            ? _sensorData.gripRight
            : (type == 'heart')
            ? _sensorData.spo2
            : (type == 'bp')
            ? _sensorData.bpSystolic
            : null;

        // Set target for mapping
        if (type == 'grip_l') _lastGripTarget = 'l';
        if (type == 'grip_r') _lastGripTarget = 'r';

        // Tentukan durasi polling berdasarkan tipe
        int maxRetries = (type == 'bp') ? 70 : (type == 'heart' ? 30 : 15);

        // Update local timestamps
        final nowTime = DateTime.now();
        if (type == 'heart')
          _sensorData = _sensorData.copyWith(
            lastHeartScan: nowTime,
            lastOxygenScan: nowTime,
          );
        if (type == 'bp')
          _sensorData = _sensorData.copyWith(lastBloodPressureScan: nowTime);
        if (type == 'grip_l')
          _sensorData = _sensorData.copyWith(lastGripLeftScan: nowTime);
        if (type == 'grip_r')
          _sensorData = _sensorData.copyWith(lastGripRightScan: nowTime);

        // Lakukan polling sampai data berubah atau timeout
        for (int i = 0; i < maxRetries; i++) {
          await Future.delayed(const Duration(seconds: 1));
          await _fetchSensorData();

          final double? newVal = (type == 'grip_l')
              ? _sensorData.gripLeft
              : (type == 'grip_r')
              ? _sensorData.gripRight
              : (type == 'heart')
              ? _sensorData.spo2
              : (type == 'bp')
              ? _sensorData.bpSystolic
              : null;

          if (newVal != null && newVal != oldVal) {
            await _saveCurrentDataToHistory(type);
            break;
          }
        }

        if (!isPartOfAll) {
          _isMeasuring = false;
          _measuringType = '';
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      return false;
    } finally {
      if (!isPartOfAll) {
        _isMeasuring = false;
        _measuringType = '';
        notifyListeners();
      }
    }
  }

  // Helper untuk simpan data terbaru ke database
  Future<void> _saveCurrentDataToHistory(String type) async {
    final data = _sensorData;
    final now = DateTime.now().toIso8601String();
    List<HealthRecordModel> records = [];

    if (type == 'heart' || type == 'all') {
      if (data.spo2 != null) {
        records.add(
          HealthRecordModel(
            type: 'Oxygen Saturation',
            value: data.spo2!.toStringAsFixed(1),
            unit: '%',
            status: data.spo2Status,
            description: 'Pengukuran saturasi oksigen via ESP32',
            recordDate: now,
          ),
        );
      }
      if (data.heartRate != null) {
        records.add(
          HealthRecordModel(
            type: 'Heart Rate',
            value: data.heartRate!.toStringAsFixed(1),
            unit: 'Bpm',
            status: data.heartRateStatus,
            description: 'Pengukuran detak jantung via ESP32',
            recordDate: now,
          ),
        );
      }
    }

    if (type == 'bp' || type == 'all') {
      if (data.bpSystolic != null && data.bpDiastolic != null) {
        records.add(
          HealthRecordModel(
            type: 'Blood Pressure',
            value:
                '${data.bpSystolic!.toStringAsFixed(0)}/${data.bpDiastolic!.toStringAsFixed(0)}',
            unit: 'mmHg',
            status: data.bpStatus,
            description: 'Pengukuran tekanan darah via ESP32',
            recordDate: now,
          ),
        );
      }
    }

    if (type == 'grip_l' ||
        type == 'grip_r' ||
        type == 'grip' ||
        type == 'all') {
      if (type == 'grip_l' || type == 'grip' || type == 'all') {
        if (data.gripLeft != null) {
          records.add(
            HealthRecordModel(
              type: 'Handgrip Left',
              value: data.gripLeft!.toStringAsFixed(1),
              unit: 'Kg',
              status: data.gripLeftStatus,
              description: 'Pengukuran kekuatan genggaman tangan kiri',
              recordDate: now,
            ),
          );
        }
      }
      if (type == 'grip_r' || type == 'grip' || type == 'all') {
        if (data.gripRight != null) {
          records.add(
            HealthRecordModel(
              type: 'Handgrip Right',
              value: data.gripRight!.toStringAsFixed(1),
              unit: 'Kg',
              status: data.gripRightStatus,
              description: 'Pengukuran kekuatan genggaman tangan kanan',
              recordDate: now,
            ),
          );
        }
      }
    }

    for (var record in records) {
      // Simpan ke SQLite lokal
      await DatabaseHelper.instance.insertHealthRecord(record);
      // Simpan ke Supabase cloud
      await SupabaseService.instance.insertHealthRecord(record);
    }
  }

  // ===== Auto-refresh =====
  void _startAutoRefresh() {
    _stopAutoRefresh();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) {
      if (!_isMeasuring) {
        refreshData();
      }
    });
  }

  void _stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  @override
  void dispose() {
    _stopAutoRefresh();
    super.dispose();
  }
}
