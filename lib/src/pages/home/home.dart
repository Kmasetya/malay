import 'package:flutter/material.dart';
import 'dart:math';
import 'package:lomba/src/pages/home/notifkasi.dart';
import 'package:lomba/src/core/medicine_schedule_service.dart';
import 'package:lomba/src/core/tutorial_overlay.dart';

import 'package:lomba/src/core/tutorial_keys.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveAnimController;

  // Month bar state
  final List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  int _selectedMonth = 0; // default: Jan

  @override
  void initState() {
    super.initState();
    _waveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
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

  // ==================== HEADER ====================
  Widget _buildHeader() {
    final now = DateTime.now();
    final List<String> monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final String currentDateStr = '${monthNames[now.month - 1]} ${now.day}, ${now.year}';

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
            // Search icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE8E8E8), width: 1),
              ),
              child: const Icon(
                Icons.search_rounded,
                color: Color(0xFF2D2D2D),
                size: 22,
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

  // ==================== MEDICATION CARDS ====================
  Widget _buildMedicationCards() {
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
            value: '95',
            unit: '%',
            lineColor: const Color(0xFFFF9B57),
            fillColor: const Color(0xFFFFF0E6),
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
            value: '98',
            unit: 'Bpm',
            lineColor: const Color(0xFFEF5350),
            fillColor: const Color(0xFFFFE0E0),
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
            value: '102',
            unit: '/ 72 mmHg',
            lineColor: const Color(0xFF42A5F5),
            fillColor: const Color(0xFFE3F2FD),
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
    required Color lineColor,
    required Color fillColor,
  }) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(16),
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
              // Icon lingkaran
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child:
                      iconWidget ??
                      Text(icon, style: const TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF5A5A5A),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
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
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Normal',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4CAF50),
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
          // Month bar
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _months.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final bool isSelected = index == _selectedMonth;
                return GestureDetector(
                  onTap: () => setState(() => _selectedMonth = index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFFF9B57)
                          : const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _months[index],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF9E9E9E),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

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
                  value: '35',
                  gradientColors: [
                    const Color(0xFFFFCC80),
                    const Color(0xFFFF9800),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildGripCard(
                  value: '12',
                  gradientColors: [
                    const Color(0xFFFFAB91),
                    const Color(0xFFFF7043),
                  ],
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
    required List<Color> gradientColors,
  }) {
    return Container(
      height: 110,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          // Ikon tangan di kiri (placeholder dengan icon)
          Positioned(
            left: 10,
            bottom: 10,
            child: Icon(
              Icons.fitness_center_rounded,
              size: 40,
              color: Colors.white.withOpacity(0.5),
            ),
          ),
          // Value di tengah
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    '\nkg',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
        schedules.sort((a, b) => _timeToMinutes(a.time).compareTo(_timeToMinutes(b.time)));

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
    final scheduleMinutes = schedule != null ? _timeToMinutes(schedule.time) : 0;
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
