import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lomba/src/core/medicine_schedule_service.dart';

/// Service yang memonitor jadwal obat dan menampilkan alarm saat waktunya tiba.
/// Otomatis mereset status isTaken dan _alreadyAlerted setiap hari baru.
class AlarmService {
  static Timer? _timer;
  static BuildContext? _context;
  static bool _isAlarmShowing = false;
  // Track jadwal yang sudah ditampilkan alarm hari ini agar tidak berulang
  static final Set<String> _alreadyAlerted = {};

  static const String _lastResetDateKey = 'alarm_last_reset_date';

  /// Mulai monitoring jadwal obat. Panggil di main widget.
  static void start(BuildContext context) {
    _context = context;
    // Cek setiap 30 detik
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkDailyReset();
      _checkSchedules();
    });
    // Cek langsung saat start
    _checkDailyReset();
    _checkSchedules();
  }

  /// Hentikan monitoring
  static void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Update context (panggil saat rebuild)
  static void updateContext(BuildContext context) {
    _context = context;
  }

  /// Reset daily alerts (panggil saat hari berganti)
  static void resetDailyAlerts() {
    _alreadyAlerted.clear();
  }

  /// Cek apakah hari sudah berganti. Jika ya, reset semua isTaken dan alerts.
  static Future<void> _checkDailyReset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final lastResetDate = prefs.getString(_lastResetDateKey);

      if (lastResetDate != todayStr) {
        // Hari baru! Reset semua status
        debugPrint('🔄 Hari baru terdeteksi ($lastResetDate → $todayStr). Mereset semua jadwal...');
        
        // Reset isTaken di semua jadwal
        await MedicineScheduleService.resetAllTaken();
        
        // Reset alert tracking
        _alreadyAlerted.clear();
        
        // Simpan tanggal reset terakhir
        await prefs.setString(_lastResetDateKey, todayStr);
        
        debugPrint('✅ Semua jadwal direset untuk hari baru.');
      }
    } catch (e) {
      debugPrint('AlarmService daily reset error: $e');
    }
  }

  static Future<void> _checkSchedules() async {
    if (_context == null || _isAlarmShowing) return;

    try {
      final schedules = await MedicineScheduleService.getSchedules();
      if (schedules.isEmpty) return;

      final now = DateTime.now();
      final currentMinutes = now.hour * 60 + now.minute;

      for (final schedule in schedules) {
        // Skip jika sudah diminum atau sudah di-alert hari ini
        if (schedule.isTaken) continue;
        if (_alreadyAlerted.contains(schedule.id)) continue;

        final scheduleMinutes = _timeToMinutes(schedule.time);
        
        // Tampilkan alarm jika waktunya sudah tiba (dalam window 2 menit)
        final diff = currentMinutes - scheduleMinutes;
        if (diff >= 0 && diff <= 2) {
          _alreadyAlerted.add(schedule.id);
          _showAlarmOverlay(schedule);
          break; // Tampilkan satu alarm per waktu
        }
      }
    } catch (e) {
      debugPrint('AlarmService error: $e');
    }
  }

  static int _timeToMinutes(String timeStr) {
    if (timeStr.isEmpty) return -1;
    final parts = timeStr.trim().split(' ');
    if (parts.length != 2) return -1;
    final timeParts = parts[0].split(':');
    if (timeParts.length != 2) return -1;

    int h = int.tryParse(timeParts[0]) ?? 0;
    final int m = int.tryParse(timeParts[1]) ?? 0;

    if (parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
    if (parts[1].toUpperCase() == 'AM' && h == 12) h = 0;

    return h * 60 + m;
  }

  static void _showAlarmOverlay(MedicineSchedule schedule) {
    if (_context == null) return;
    _isAlarmShowing = true;

    showDialog(
      context: _context!,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      builder: (dialogContext) => _AlarmDialog(
        schedule: schedule,
        onDismiss: () async {
          _isAlarmShowing = false;
          Navigator.of(dialogContext).pop();
          
          // Snooze 1 menit: Munculkan lagi jika masih belum diminum
          Timer(const Duration(minutes: 1), () async {
            final schedules = await MedicineScheduleService.getSchedules();
            try {
              final latest = schedules.firstWhere((s) => s.id == schedule.id);
              if (!latest.isTaken) {
                // Tampilkan ulang
                _showAlarmOverlay(latest);
              }
            } catch (_) {}
          });
        },
        onTaken: () async {
          await MedicineScheduleService.toggleTaken(schedule.id);
          _isAlarmShowing = false;
          Navigator.of(dialogContext).pop();
        },
      ),
    ).then((_) {
      _isAlarmShowing = false;
    });
  }
}

/// Widget alarm dialog yang tampil seperti alarm nyata
class _AlarmDialog extends StatefulWidget {
  final MedicineSchedule schedule;
  final VoidCallback onDismiss;
  final VoidCallback onTaken;

  const _AlarmDialog({
    required this.schedule,
    required this.onDismiss,
    required this.onTaken,
  });

  @override
  State<_AlarmDialog> createState() => _AlarmDialogState();
}

class _AlarmDialogState extends State<_AlarmDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  Timer? _vibrateTimer;
  String _currentTime = '';

  String _formatCurrentTime() {
    final now = DateTime.now();
    int h = now.hour;
    final int m = now.minute;
    final String period = h >= 12 ? 'PM' : 'AM';
    if (h == 0) h = 12;
    else if (h > 12) h -= 12;
    return '${h.toString()}:${m.toString().padLeft(2, '0')} $period';
  }

  @override
  void initState() {
    super.initState();
    _currentTime = _formatCurrentTime();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Getar berulang setiap detik selama alarm muncul, dan update waktu sekarang
    _vibrateTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      HapticFeedback.heavyImpact();
      if (mounted) {
        setState(() {
          _currentTime = _formatCurrentTime();
        });
      }
    });
  }

  @override
  void dispose() {
    _vibrateTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMinumType = widget.schedule.type == 'minum';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A237E), Color(0xFF0D1B3E)],
          ),
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A237E).withOpacity(0.5),
              blurRadius: 40,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Alarm icon with pulse
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.15),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      isMinumType
                          ? Icons.water_drop_rounded
                          : Icons.medication_rounded,
                      size: 48,
                      color: Colors.white,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 28),

            // Time (Sekarang dinamis mengikuti jam saat ini)
            Text(
              _currentTime,
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w200,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),

            const SizedBox(height: 12),

            // Label
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                widget.schedule.label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 8),

            // Subtitle
            Text(
              isMinumType
                  ? 'Waktunya minum sesuai jadwal!\n(Jadwal: ${widget.schedule.time})'
                  : 'Waktunya minum obat!\n(Jadwal: ${widget.schedule.time})',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withOpacity(0.6),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 40),

            // Buttons
            Row(
              children: [
                // Snooze / Tutup
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onDismiss,
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: const Center(
                        child: Text(
                          'Nanti',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                // Sudah diminum
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onTaken,
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF4CAF50).withOpacity(0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          'Sudah Minum',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
