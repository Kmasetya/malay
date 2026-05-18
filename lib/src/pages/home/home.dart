import 'package:flutter/material.dart';
import 'dart:math';
import 'package:lomba/src/pages/home/notifkasi.dart';
import 'package:lomba/src/pages/home/iot_settings.dart';
import 'package:lomba/src/core/medicine_schedule_service.dart';
import 'package:lomba/src/core/tutorial_overlay.dart';
import 'package:lomba/src/core/iot_service.dart';
import 'package:lomba/src/core/database_helper.dart';

import 'package:lomba/src/core/tutorial_keys.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveAnimController;
  final IoTService _iotService = IoTService.instance;

  // Gender bar state
  final List<String> _gender = ['Male', 'Female'];
  int _selectedGender = 0; // default: Pria

  @override
  void initState() {
    super.initState();
    _waveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _iotService.init();
    _iotService.addListener(_onIoTUpdate);
  }

  void _onIoTUpdate() {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    _iotService.removeListener(_onIoTUpdate);
    _waveAnimController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: SafeArea(
        child: Column(
          children: [
            // ===== HEADER (FIXED / NOT SCROLLABLE) =====
            Padding(
              key: TutorialKeys.headerKey,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: _buildHeader(),
            ),

            // ===== SCROLLABLE CONTENT =====
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),

                    // ===== TODAY MEDICATION =====
                    const Text(
                      'Today medication',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      key: TutorialKeys.medicationKey,
                      child: _buildMedicationCards(),
                    ),
                    const SizedBox(height: 24),

                    // ===== HAND GRIP STRENGTH =====
                    const Text(
                      'Hand Grip Strength',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      key: TutorialKeys.handGripKey,
                      child: _buildHandGripSection(),
                    ),
                    const SizedBox(height: 24),

                    // ===== REMINDER =====
                    const Text(
                      'Reminder',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      key: TutorialKeys.reminderKey,
                      child: _buildReminderSection(),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== HELPERS ====================
  String _formatScanTime(DateTime? dt) {
    if (dt == null) return 'Never';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 30) return 'Just now';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatScanTimeOxygen(DateTime? dt) {
    if (dt == null) return 'Never';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 40) return 'Just now';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatScanTimeBP(DateTime? dt) {
    if (dt == null) return 'Never';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 90) return 'Just now';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatScanTimeAll(DateTime? dt) {
    if (dt == null) return 'Never';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 180) return 'Just now';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  // ==================== HEADER ====================
  Widget _buildHeader() {
    final now = DateTime.now();
    final List<String> monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final String currentDateStr =
        '${monthNames[now.month - 1]} ${now.day}, ${now.year}';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Health Overview',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2D2D2D),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                currentDateStr,
                style: const TextStyle(fontSize: 14, color: Color(0xFF9E9E9E)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Row(
          children: [
            // IoT connection indicator + settings
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const IoTSettingsPage()),
              ).then((_) => setState(() {})),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _iotService.isConnected
                      ? const Color(0xFFE8F5E9)
                      : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _iotService.isConnected
                        ? const Color(0xFF4CAF50)
                        : const Color(0xFFE8E8E8),
                    width: 1,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      _iotService.isConnected
                          ? Icons.bluetooth_connected_rounded
                          : Icons.bluetooth_rounded,
                      color: _iotService.isConnected
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFF9E9E9E),
                      size: 22,
                    ),
                    // Green dot indicator
                    if (_iotService.isConnected)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF4CAF50),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Notification icon
            GestureDetector(
              key: TutorialKeys.notifKey,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotifkasiPage()),
              ),
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF0E6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_rounded,
                  color: Color(0xFFFF9B57),
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ==================== MEDICATION CARDS (Real-time ESP32 data) ====================
  Widget _buildMedicationCards() {
    final data = _iotService.sensorData;
    final connected = _iotService.isConnected;

    // SpO2 value
    final spo2Value = data.hasSpo2 ? data.spo2!.toStringAsFixed(0) : '--';
    final spo2Status = data.spo2Status;

    // Heart Rate value
    final hrValue = data.hasHeartRate
        ? data.heartRate!.toStringAsFixed(0)
        : '--';
    final hrStatus = data.heartRateStatus;

    // Blood Pressure value
    final bpValue = data.hasBloodPressure
        ? data.bpSystolic!.toStringAsFixed(0)
        : '--';
    final bpUnit = data.hasBloodPressure
        ? '/ ${data.bpDiastolic!.toStringAsFixed(0)} mmHg'
        : 'mmHg';
    final bpStatus = data.bpStatus;

    //all scan
    final lastHeartScan = data.lastHeartScan;
    final lastBloodPressureScan = data.lastBloodPressureScan;
    final lastOxygenScan = data.lastOxygenScan;

    return SizedBox(
      height: 170,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          _buildMedicationCard(
            icon: '🫁',
            iconBgColor: const Color(0xFFFFF0E6),
            title: 'Oxygen Saturation',
            value: spo2Value,
            unit: '%',
            status: spo2Status,
            lineColor: const Color(0xFFFF9B57),
            fillColor: const Color(0xFFFFF0E6),
            measureType: 'heart',
            lastScan: _formatScanTimeOxygen(lastOxygenScan),
          ),
          const SizedBox(width: 12),
          _buildMedicationCard(
            icon: '',
            iconWidget: const Icon(
              Icons.favorite_rounded,
              color: Color(0xFFEF5350),
              size: 20,
            ),
            iconBgColor: const Color(0xFFFFE0E0),
            title: 'Heart Rate',
            value: hrValue,
            unit: 'Bpm',
            status: hrStatus,
            lineColor: const Color(0xFFEF5350),
            fillColor: const Color(0xFFFFE0E0),
            measureType: 'heart',
            lastScan: _formatScanTimeOxygen(lastHeartScan),
          ),
          const SizedBox(width: 12),
          _buildMedicationCard(
            icon: '',
            iconWidget: const Icon(
              Icons.water_drop_rounded,
              color: Color(0xFF42A5F5),
              size: 20,
            ),
            iconBgColor: const Color(0xFFE3F2FD),
            title: 'Blood Pressure',
            value: bpValue,
            unit: bpUnit,
            status: bpStatus,
            lineColor: const Color(0xFF42A5F5),
            fillColor: const Color(0xFFE3F2FD),
            measureType: 'bp',
            lastScan: _formatScanTimeBP(lastBloodPressureScan),
          ),
          const SizedBox(width: 12),
          _buildMedicationCard(
            icon: '',
            iconWidget: const Icon(
              Icons.monitor_heart,
              color: Color(0xFF67B5C6),
              size: 20,
            ),
            iconBgColor: const Color(0xFFE0F7FA),
            title: 'All Scan',
            value: 'Full',
            unit: 'Scan',
            status:
                _iotService.isMeasuring && _iotService.measuringType == 'all'
                ? 'Busy'
                : 'Ready',
            lineColor: const Color(0xFF67B5C6),
            fillColor: const Color(0xFFE0F7FA),
            measureType: 'all',
            lastScan: _formatScanTimeAll(lastBloodPressureScan),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicationCard({
    required String icon,
    Widget? iconWidget,
    required Color iconBgColor,
    required String title,
    required String value,
    required String unit,
    String status = 'N/A',
    required Color lineColor,
    required Color fillColor,
    String? measureType,
    String lastScan = 'Never',
  }) {
    final bool connected = _iotService.isConnected;
    final bool isActive =
        connected &&
        _iotService.isMeasuring &&
        measureType != null &&
        _iotService.measuringType == measureType;

    // Determine status badge colors
    Color statusColor;
    Color statusBg;
    switch (status) {
      case 'Normal':
        statusColor = const Color(0xFF4CAF50);
        statusBg = const Color(0xFFE8F5E9);
        break;
      case 'Warning':
        statusColor = const Color(0xFFFF9800);
        statusBg = const Color(0xFFFFF3E0);
        break;
      case 'Danger':
        statusColor = const Color(0xFFEF5350);
        statusBg = const Color(0xFFFFEBEE);
        break;
      default:
        statusColor = const Color(0xFF9E9E9E);
        statusBg = const Color(0xFFF5F5F5);
    }

    return GestureDetector(
      onTap: () async {
        if (!connected) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '⚠️ Perangkat belum terhubung. Hubungkan via WiFi di Settings.',
              ),
              backgroundColor: Color(0xFFEF5350),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        if (measureType == null || _iotService.isMeasuring) return;

        final success = await _iotService.triggerMeasurement(measureType);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                success
                    ? '✅ Pengukuran $title selesai!'
                    : '❌ Pengukuran $title gagal, coba lagi',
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
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 280,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? lineColor : Colors.transparent,
            width: 2,
          ),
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
                // Icon lingkaran
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: isActive
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: lineColor,
                            ),
                          )
                        : (iconWidget ??
                              Text(icon, style: const TextStyle(fontSize: 18))),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isActive ? 'Mengukur...' : title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isActive ? lineColor : const Color(0xFF5A5A5A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (!isActive)
                        Text(
                          'Last: $lastScan',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[400],
                          ),
                        ),
                    ],
                  ),
                ),
                // Tap indicator saat connected
                if (connected && !isActive && measureType != null)
                  Icon(
                    Icons.touch_app_rounded,
                    color: lineColor.withOpacity(0.4),
                    size: 18,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            // Value + Unit + Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2D2D2D),
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    unit,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF9E9E9E),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Chart (animated)
            Expanded(
              child: AnimatedBuilder(
                animation: _waveAnimController,
                builder: (context, child) {
                  return CustomPaint(
                    size: const Size(double.infinity, 60),
                    painter: _WaveChartPainter(
                      lineColor: lineColor,
                      fillColor: fillColor,
                      animationValue: _waveAnimController.value,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== HAND GRIP STRENGTH ====================
  Widget _buildHandGripSection() {
    return Container(
      width: double.infinity,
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
        children: [
          // Labels
          const Row(
            children: [
              Expanded(
                child: Center(
                  child: Text(
                    'Left Hand',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF5A5A5A),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    'Right Hand',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF5A5A5A),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hand grip cards
          Row(
            children: [
              Expanded(
                child: _buildGripCard(
                  value: _iotService.sensorData.hasGripLeft
                      ? _iotService.sensorData.gripLeft!.toStringAsFixed(1)
                      : '--',
                  label: 'Left Hand',
                  gradientColors: [
                    const Color(0xFFFFCC80),
                    const Color(0xFFFF9800),
                  ],
                  measureType: 'grip_l',
                  lastScan: _formatScanTime(
                    _iotService.sensorData.lastGripLeftScan,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildGripCard(
                  value: _iotService.sensorData.hasGripRight
                      ? _iotService.sensorData.gripRight!.toStringAsFixed(1)
                      : '--',
                  label: 'Right Hand',
                  gradientColors: [
                    const Color(0xFFFFAB91),
                    const Color(0xFFFF7043),
                  ],
                  measureType: 'grip_r',
                  lastScan: _formatScanTime(
                    _iotService.sensorData.lastGripRightScan,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGripCard({
    required String value,
    String? label,
    required List<Color> gradientColors,
    String? measureType,
    String lastScan = 'Never',
  }) {
    final bool connected = _iotService.isConnected;
    final bool isActive =
        connected &&
        _iotService.isMeasuring &&
        measureType != null &&
        _iotService.measuringType == measureType;

    return GestureDetector(
      onTap: () async {
        if (!connected) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '⚠️ Perangkat belum terhubung. Hubungkan via WiFi di Settings.',
              ),
              backgroundColor: Color(0xFFEF5350),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        if (measureType == null || _iotService.isMeasuring) return;

        final success = await _iotService.triggerMeasurement(measureType);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                success
                    ? '✅ Pengukuran ${label ?? "Handgrip"} selesai!'
                    : '❌ Pengukuran ${label ?? "Handgrip"} gagal, coba lagi',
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
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 110,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? Colors.white : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.last.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Icon while measuring
            if (isActive)
              const Center(
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Colors.white,
                  ),
                ),
              ),

            // Ikon tangan di kiri (placeholder dengan icon)
            if (!isActive)
              Positioned(
                left: 10,
                bottom: 10,
                child: Opacity(
                  opacity: 0.2,
                  child: Icon(
                    label?.contains('Left') == true
                        ? Icons.front_hand_rounded
                        : Icons.back_hand_rounded,
                    size: 80,
                    color: Colors.white,
                  ),
                ),
              ),

            // Value + Label
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isActive ? 'Measuring...' : (label ?? 'Grip'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                      if (!isActive)
                        Text(
                          lastScan,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.white.withOpacity(0.5),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        value,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'Kg',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (connected && !isActive && measureType != null)
                        const Icon(
                          Icons.touch_app_rounded,
                          color: Colors.white70,
                          size: 20,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _timeToMinutes(String timeStr) {
    if (timeStr.isEmpty) return 0;
    final parts = timeStr.trim().split(' ');
    if (parts.length != 2) return 0;
    final timeParts = parts[0].split(':');
    if (timeParts.length != 2) return 0;

    int h = int.tryParse(timeParts[0]) ?? 0;
    final int m = int.tryParse(timeParts[1]) ?? 0;

    if (parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
    if (parts[1].toUpperCase() == 'AM' && h == 12) h = 0;

    return h * 60 + m;
  }

  // ==================== REMINDER ====================
  Widget _buildReminderSection() {
    return FutureBuilder<List<MedicineSchedule>>(
      future: MedicineScheduleService.getSchedules(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final schedules = snapshot.data ?? [];
        if (schedules.isEmpty) {
          return _buildSingleReminderCard(null);
        }

        // Urutkan jadwal berdasarkan waktu
        schedules.sort(
          (a, b) => _timeToMinutes(a.time).compareTo(_timeToMinutes(b.time)),
        );

        return Column(
          children: schedules.map((s) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildSingleReminderCard(s),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildSingleReminderCard(MedicineSchedule? schedule) {
    final titleText = schedule != null
        ? 'Jadwal minum ${schedule.type == 'minum' ? 'sesuai jadwal' : 'obat'} - ${schedule.label} pada jam ${schedule.time}. Pastikan Anda mengonsumsinya tepat waktu agar manfaatnya tetap optimal.'
        : 'Waktunya minum obat sesuai jadwal. Pastikan Anda mengonsumsinya tepat waktu agar manfaatnya tetap optimal dan kondisi kesehatan tetap terjaga.';

    final isTaken = schedule?.isTaken ?? false;

    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final scheduleMinutes = schedule != null
        ? _timeToMinutes(schedule.time)
        : 0;
    // Anggap sudah masuk waktu jika waktu sekarang >= waktu jadwal
    final bool isTime = schedule == null || currentMinutes >= scheduleMinutes;

    String buttonText = 'Tekan jika sudah minum obat';
    if (schedule != null) {
      if (isTaken) {
        buttonText = 'Sudah diminum';
      } else if (!isTime) {
        buttonText = 'Tunggu jadwal (${schedule.time})';
      }
    }

    return Container(
      width: double.infinity,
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
              // Pill icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isTaken
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFE3F2FD),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    schedule?.type == 'minum'
                        ? Icons.water_drop_rounded
                        : Icons.medication_rounded,
                    color: isTaken
                        ? const Color(0xFF4CAF50)
                        : const Color(0xFF42A5F5),
                    size: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Button
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    if (schedule != null) {
                      await MedicineScheduleService.toggleTaken(schedule.id);
                      setState(() {});
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isTaken
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFF2D2D2D),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      buttonText,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            titleText,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Color(0xFF757575),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== CUSTOM PAINTERS ====================

class _WaveChartPainter extends CustomPainter {
  final Color lineColor;
  final Color fillColor;
  final double animationValue;

  _WaveChartPainter({
    required this.lineColor,
    required this.fillColor,
    this.animationValue = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor.withOpacity(0.4)
      ..style = PaintingStyle.fill;

    final path = Path();
    final fillPath = Path();

    // Generate animated sine wave points
    const int pointCount = 50;
    final double phase = animationValue * 2 * pi;
    final points = <Offset>[];

    for (int i = 0; i <= pointCount; i++) {
      final double x = size.width * i / pointCount;
      final double normalizedX = i / pointCount;

      // Combine two sine waves for organic look
      final double y =
          size.height * 0.5 +
          sin(normalizedX * 2 * pi + phase) * size.height * 0.25 +
          sin(normalizedX * 4 * pi + phase * 1.5) * size.height * 0.1;

      points.add(Offset(x, y.clamp(0, size.height)));
    }

    // Draw line path
    path.moveTo(points[0].dx, points[0].dy);
    fillPath.moveTo(points[0].dx, size.height);
    fillPath.lineTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      final cp1x = points[i].dx + (points[i + 1].dx - points[i].dx) / 2;
      final cp1y = points[i].dy;
      final cp2x = points[i].dx + (points[i + 1].dx - points[i].dx) / 2;
      final cp2y = points[i + 1].dy;

      path.cubicTo(cp1x, cp1y, cp2x, cp2y, points[i + 1].dx, points[i + 1].dy);
      fillPath.cubicTo(
        cp1x,
        cp1y,
        cp2x,
        cp2y,
        points[i + 1].dx,
        points[i + 1].dy,
      );
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WaveChartPainter oldDelegate) =>
      oldDelegate.animationValue != animationValue;
}
