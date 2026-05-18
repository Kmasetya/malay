import 'package:flutter/material.dart';
import 'package:lomba/src/core/iot_service.dart';
import 'package:wifi_iot/wifi_iot.dart';

/// Halaman settings untuk menghubungkan ESP32 Health Monitor via WiFi AP
/// Halaman ini HANYA untuk koneksi — pengukuran dilakukan di halaman Home.
class IoTSettingsPage extends StatefulWidget {
  const IoTSettingsPage({super.key});

  @override
  State<IoTSettingsPage> createState() => _IoTSettingsPageState();
}

class _IoTSettingsPageState extends State<IoTSettingsPage> {
  final TextEditingController _ipController = TextEditingController();
  final IoTService _iotService = IoTService.instance;
  bool _isTesting = false;
  String? _testResult;
  bool _isConnecting = false;
  String? _wifiPassword;

  @override
  void initState() {
    super.initState();
    _ipController.text = _iotService.deviceIp ?? '';
    _iotService.addListener(_onServiceUpdate);
    // Auto scan saat halaman dibuka
    _iotService.scanForESP32();
  }

  @override
  void dispose() {
    _ipController.dispose();
    _iotService.removeListener(_onServiceUpdate);
    super.dispose();
  }

  void _onServiceUpdate() {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  Future<void> _testConnection() async {
    final ip = _ipController.text.trim();
    if (ip.isEmpty) {
      setState(() => _testResult = 'Masukkan IP address terlebih dahulu');
      return;
    }

    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    final success = await _iotService.testConnection(ip);

    setState(() {
      _isTesting = false;
      _testResult = success
          ? '✅ Koneksi berhasil ke $ip'
          : '❌ Gagal terhubung ke $ip';
    });
  }

  Future<void> _saveAndConnect() async {
    final ip = _ipController.text.trim();
    if (ip.isEmpty) return;

    await _iotService.setDeviceIp(ip);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _iotService.isConnected
                ? '✅ Terhubung ke ESP32 ($ip)'
                : '⚠️ IP disimpan, tapi belum bisa terhubung',
          ),
          backgroundColor: _iotService.isConnected
              ? const Color(0xFF4CAF50)
              : const Color(0xFFFF9800),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _disconnect() async {
    await _iotService.disconnectDevice();
    _ipController.clear();
    setState(() => _testResult = null);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Perangkat telah diputuskan'),
          backgroundColor: const Color(0xFF757575),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _connectToWifi(WifiNetwork network) async {
    final ssid = network.ssid ?? '';
    if (ssid.isEmpty) return;

    setState(() => _isConnecting = true);

    // Tampilkan dialog password jika diperlukan
    // Untuk ESP32 AP biasanya open network (tanpa password)
    final success = await _iotService.connectToESP32AP(
      ssid: ssid,
      password: _wifiPassword ?? '',
    );

    setState(() => _isConnecting = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success ? '✅ Terhubung ke $ssid' : '❌ Gagal terhubung ke $ssid',
          ),
          backgroundColor: success
              ? const Color(0xFF4CAF50)
              : const Color(0xFFEF5350),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  Future<void> _autoConnect() async {
    setState(() => _isConnecting = true);

    final success = await _iotService.autoConnect();

    setState(() => _isConnecting = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? '✅ Terhubung otomatis ke ESP32'
                : '❌ Tidak ditemukan perangkat HealthMonitor_ESP',
          ),
          backgroundColor: success
              ? const Color(0xFF4CAF50)
              : const Color(0xFFEF5350),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF2D2D2D)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Perangkat IoT',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2D2D2D),
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== CONNECTION STATUS CARD =====
            _buildConnectionStatusCard(),
            const SizedBox(height: 20),

            // ===== AUTO CONNECT (Quick connect) =====
            if (!_iotService.isConnected) ...[
              _buildAutoConnectCard(),
              const SizedBox(height: 20),

              // ===== WIFI SCAN =====
              _buildWifiScanSection(),
              const SizedBox(height: 20),

              // ===== MANUAL IP INPUT (Fallback) =====
              _buildIpInputSection(),
            ],

            // ===== SENSOR STATUS (tampil saat connected) =====
            if (_iotService.isConnected) ...[
              const SizedBox(height: 20),
              _buildSensorStatusSection(),
              const SizedBox(height: 20),
              _buildDisconnectButton(),
            ],
          ],
        ),
      ),
    );
  }

  // ==================== CONNECTION STATUS ====================
  Widget _buildConnectionStatusCard() {
    final connected = _iotService.isConnected;
    final battery = _iotService.deviceStatus.battery;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: connected
              ? [const Color(0xFF4CAF50), const Color(0xFF66BB6A)]
              : [const Color(0xFF757575), const Color(0xFF9E9E9E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color:
                (connected ? const Color(0xFF4CAF50) : const Color(0xFF757575))
                    .withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              connected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  connected ? 'Terhubung' : 'Tidak Terhubung',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  connected
                      ? '${_iotService.connectedSSID ?? _iotService.deviceIp} • Battery: $battery%'
                      : 'Hubungkan perangkat ESP32 via WiFi',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
          if (connected)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    battery > 60
                        ? Icons.battery_full_rounded
                        : battery > 20
                        ? Icons.battery_3_bar_rounded
                        : Icons.battery_alert_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$battery%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ==================== AUTO CONNECT ====================
  Widget _buildAutoConnectCard() {
    return GestureDetector(
      onTap: _isConnecting ? null : _autoConnect,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF42A5F5), Color(0xFF1E88E5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF42A5F5).withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: _isConnecting
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.wifi_find_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isConnecting ? 'Menghubungkan...' : 'Hubungkan Otomatis',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Cari & hubungkan ke ${IoTService.defaultSSIDPrefix}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.85),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white.withOpacity(0.7),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  // ==================== WIFI SCAN ====================
  Widget _buildWifiScanSection() {
    final isScanning = _iotService.isScanning;
    final networks = _iotService.availableNetworks;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jaringan WiFi ESP32',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Perangkat StrokeSense yang terdeteksi',
                      style: TextStyle(fontSize: 12, color: Color(0xFF9E9E9E)),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: isScanning ? null : () => _iotService.scanForESP32(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isScanning)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF42A5F5),
                          ),
                        )
                      else
                        const Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: Color(0xFF42A5F5),
                        ),
                      const SizedBox(width: 6),
                      Text(
                        isScanning ? 'Scanning...' : 'Scan',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF42A5F5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Network list
          if (isScanning && networks.isEmpty)
            _buildScanningPlaceholder()
          else if (networks.isEmpty)
            _buildNoNetworksFound()
          else
            ...networks.map((n) => _buildNetworkTile(n)),
        ],
      ),
    );
  }

  Widget _buildScanningPlaceholder() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      child: const Column(
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: Color(0xFF42A5F5),
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Mencari perangkat...',
            style: TextStyle(fontSize: 14, color: Color(0xFF9E9E9E)),
          ),
        ],
      ),
    );
  }

  Widget _buildNoNetworksFound() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Icon(Icons.wifi_off_rounded, size: 36, color: Color(0xFFBDBDBD)),
          SizedBox(height: 8),
          Text(
            'Tidak ada perangkat StrokeSense ditemukan',
            style: TextStyle(fontSize: 13, color: Color(0xFF9E9E9E)),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4),
          Text(
            'Pastikan ESP32 menyala dan dalam mode AP',
            style: TextStyle(fontSize: 12, color: Color(0xFFBDBDBD)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkTile(WifiNetwork network) {
    final ssid = network.ssid ?? 'Unknown';
    final level = network.level ?? -100;

    // Determine signal strength icon
    IconData signalIcon;
    Color signalColor;
    if (level > -50) {
      signalIcon = Icons.wifi_rounded;
      signalColor = const Color(0xFF4CAF50);
    } else if (level > -70) {
      signalIcon = Icons.wifi_rounded;
      signalColor = const Color(0xFFFF9800);
    } else {
      signalIcon = Icons.wifi_1_bar_rounded;
      signalColor = const Color(0xFFEF5350);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: _isConnecting ? null : () => _connectToWifi(network),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F9F9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8E8E8)),
          ),
          child: Row(
            children: [
              Icon(signalIcon, color: signalColor, size: 24),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ssid,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    Text(
                      'Signal: ${level}dBm',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF9E9E9E),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF42A5F5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Hubungkan',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== MANUAL IP INPUT (Fallback) ====================
  Widget _buildIpInputSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.settings_ethernet_rounded,
                size: 20,
                color: Color(0xFF9E9E9E),
              ),
              SizedBox(width: 8),
              Text(
                'Koneksi Manual (Fallback)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D2D2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Masukkan IP address ESP32 jika auto-connect gagal',
            style: TextStyle(fontSize: 13, color: Color(0xFF9E9E9E)),
          ),
          const SizedBox(height: 16),
          // IP Input
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: _ipController,
              keyboardType: TextInputType.number,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2D2D2D),
              ),
              decoration: InputDecoration(
                hintText: '192.168.4.1',
                hintStyle: const TextStyle(color: Color(0xFFBDBDBD)),
                prefixIcon: const Icon(
                  Icons.wifi_rounded,
                  color: Color(0xFF9E9E9E),
                ),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                suffixIcon: _ipController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.clear_rounded,
                          color: Color(0xFF9E9E9E),
                          size: 20,
                        ),
                        onPressed: () {
                          _ipController.clear();
                          setState(() => _testResult = null);
                        },
                      )
                    : null,
              ),
              onChanged: (_) => setState(() => _testResult = null),
            ),
          ),
          const SizedBox(height: 12),

          // Test result
          if (_testResult != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _testResult!.startsWith('✅')
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFFFFEBEE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _testResult!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _testResult!.startsWith('✅')
                      ? const Color(0xFF4CAF50)
                      : const Color(0xFFEF5350),
                ),
              ),
            ),
          if (_testResult != null) const SizedBox(height: 12),

          // Buttons
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  label: _isTesting ? 'Testing...' : 'Test Koneksi',
                  icon: Icons.speed_rounded,
                  color: const Color(0xFF42A5F5),
                  onTap: _isTesting ? null : _testConnection,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  label: 'Hubungkan',
                  icon: Icons.link_rounded,
                  color: const Color(0xFF4CAF50),
                  onTap: _saveAndConnect,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== SENSOR STATUS ====================
  Widget _buildSensorStatusSection() {
    final status = _iotService.deviceStatus;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Status Sensor',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2D2D2D),
            ),
          ),
          const SizedBox(height: 16),
          _buildSensorRow('MAX30102', 'HR + SpO2', status.max30102Ok),
          const SizedBox(height: 10),
          _buildSensorRow('HX711', 'Handgrip', status.hx711Ok),
          const SizedBox(height: 10),
          _buildSensorRow('ADS1115', 'Tensimeter', status.ads1115Ok),
        ],
      ),
    );
  }

  Widget _buildSensorRow(String sensor, String description, bool isOk) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isOk ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isOk ? Icons.check_circle_rounded : Icons.error_rounded,
            color: isOk ? const Color(0xFF4CAF50) : const Color(0xFFEF5350),
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sensor,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              Text(
                description,
                style: const TextStyle(fontSize: 12, color: Color(0xFF9E9E9E)),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isOk ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            isOk ? 'OK' : 'ERROR',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isOk ? const Color(0xFF4CAF50) : const Color(0xFFEF5350),
            ),
          ),
        ),
      ],
    );
  }

  // ==================== DISCONNECT ====================
  Widget _buildDisconnectButton() {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: _disconnect,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEBEE),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.link_off_rounded, color: Color(0xFFEF5350), size: 20),
              SizedBox(width: 8),
              Text(
                'Putuskan Perangkat',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFEF5350),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== HELPER ====================
  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
