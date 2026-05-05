import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lomba/src/core/medicine_schedule_service.dart';
import 'package:lomba/src/core/notification_service.dart';

/// Halaman alarm full-screen yang muncul saat notifikasi alarm diterima.
/// Tampil seperti alarm jam sungguhan — memenuhi seluruh layar,
/// bisa muncul di atas lock screen.
class AlarmScreen extends StatefulWidget {
  /// ID jadwal obat yang sedang alarm
  final String scheduleId;
  final String scheduleName;
  final String scheduleTime;
  final String scheduleType;

  const AlarmScreen({
    super.key,
    required this.scheduleId,
    required this.scheduleName,
    required this.scheduleTime,
    required this.scheduleType,
  });

  static bool _isVisible = false;

  /// Helper untuk menampilkan AlarmScreen dengan aman (menghindari duplikat)
  static void show({
    required BuildContext context,
    required String scheduleId,
    required String scheduleName,
    required String scheduleTime,
    required String scheduleType,
  }) {
    if (_isVisible) return;
    _isVisible = true;
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => AlarmScreen(
          scheduleId: scheduleId,
          scheduleName: scheduleName,
          scheduleTime: scheduleTime,
          scheduleType: scheduleType,
        ),
      ),
    ).then((_) {
      _isVisible = false;
    });
  }

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late Animation<double> _pulseAnim;
  late Animation<double> _waveAnim;
  Timer? _vibrateTimer;
  Timer? _clockTimer;
  String _currentTime = '';
  String _currentDate = '';
  bool _isTaking = false;

  @override
  void initState() {
    super.initState();
    _updateClock();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _updateClock());

    // Animasi pulse pada ikon
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Animasi gelombang di belakang ikon
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _waveAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.easeOut),
    );

    // Getar setiap 1 detik
    _vibrateTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      HapticFeedback.heavyImpact();
    });
  }

  void _updateClock() {
    final now = DateTime.now();
    int h = now.hour;
    final int m = now.minute;
    final String ampm = h >= 12 ? 'PM' : 'AM';
    if (h == 0) h = 12;
    else if (h > 12) h -= 12;

    const days = ['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu','Minggu'];
    const months = [
      'Januari','Februari','Maret','April','Mei','Juni',
      'Juli','Agustus','September','Oktober','November','Desember'
    ];

    if (mounted) {
      setState(() {
        _currentTime = '${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')} $ampm';
        _currentDate =
            '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _vibrateTimer?.cancel();
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _onTaken() async {
    if (_isTaking) return;
    setState(() => _isTaking = true);
    _vibrateTimer?.cancel();

    await MedicineScheduleService.toggleTaken(widget.scheduleId);

    // Batalkan notifikasi
    final notifId = widget.scheduleId.hashCode.abs() % 100000;
    await FlutterLocalNotificationsPlugin().cancel(notifId);
    await NotificationService.cancelForMedicine(widget.scheduleId);

    if (mounted) Navigator.of(context).pop();
  }

  void _onSnooze() {
    _vibrateTimer?.cancel();
    // Kembali ke app, alarm akan muncul lagi dalam 1 menit dari AlarmService
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isMinumType = widget.scheduleType == 'minum';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // ===== BACKGROUND GRADIENT =====
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0D1B3E),
                  Color(0xFF1A237E),
                  Color(0xFF0A2240),
                ],
              ),
            ),
          ),

          // ===== ANIMATED WAVE CIRCLES =====
          Center(
            child: AnimatedBuilder(
              animation: _waveAnim,
              builder: (context, child) {
                return Stack(
                  alignment: Alignment.center,
                  children: List.generate(3, (i) {
                    final delay = i * 0.33;
                    final progress = (_waveAnim.value + delay) % 1.0;
                    return Container(
                      width: 100 + (progress * 200),
                      height: 100 + (progress * 200),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity((1 - progress) * 0.25),
                          width: 1.5,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),

          // ===== MAIN CONTENT =====
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 1),

                // Tanggal
                Text(
                  _currentDate,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.6),
                    letterSpacing: 0.5,
                  ),
                ),

                const SizedBox(height: 8),

                // Jam besar
                Text(
                  _currentTime,
                  style: const TextStyle(
                    fontSize: 72,
                    fontWeight: FontWeight.w200,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),

                const Spacer(flex: 1),

                // Ikon alarm dengan pulse
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (context, child) => Transform.scale(
                    scale: _pulseAnim.value,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.12),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.1),
                            blurRadius: 30,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: Icon(
                        isMinumType
                            ? Icons.water_drop_rounded
                            : Icons.medication_rounded,
                        size: 56,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                // Label obat
                Text(
                  isMinumType ? 'Waktunya Minum!' : 'Waktunya Minum Obat!',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),

                const SizedBox(height: 12),

                // Nama jadwal
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: Text(
                    widget.scheduleName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Jadwal: ${widget.scheduleTime}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),

                const Spacer(flex: 2),

                // ===== TOMBOL AKSI =====
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Row(
                    children: [
                      // Tombol Nanti (Snooze)
                      Expanded(
                        child: GestureDetector(
                          onTap: _onSnooze,
                          child: Container(
                            height: 64,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.25),
                                width: 1.5,
                              ),
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.snooze_rounded,
                                    color: Colors.white70, size: 22),
                                SizedBox(height: 2),
                                Text(
                                  'Nanti',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 16),

                      // Tombol Sudah Minum
                      Expanded(
                        flex: 2,
                        child: GestureDetector(
                          onTap: _onTaken,
                          child: Container(
                            height: 64,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF43A047), Color(0xFF1B5E20)],
                              ),
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF4CAF50).withOpacity(0.5),
                                  blurRadius: 20,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: _isTaking
                                ? const Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check_circle_rounded,
                                          color: Colors.white, size: 22),
                                      SizedBox(height: 2),
                                      Text(
                                        'Sudah Minum ✓',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 48),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
