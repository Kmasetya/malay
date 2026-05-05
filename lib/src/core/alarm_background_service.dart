import 'dart:async';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:lomba/src/core/medicine_schedule_service.dart';
import 'package:lomba/src/core/notification_service.dart';
import 'package:lomba/src/pages/alarm/alarm_screen.dart';

// ===== TASK HANDLER (berjalan di isolate terpisah saat background) =====
@pragma('vm:entry-point')
void startAlarmTaskCallback() {
  FlutterForegroundTask.setTaskHandler(AlarmTaskHandler());
}

class AlarmTaskHandler extends TaskHandler {
  Timer? _timer;
  final Set<String> _alreadyAlerted = {};
  String? _lastResetDate;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    debugPrint('⏰ AlarmBackgroundService started');
    _startChecking();
  }

  void _startChecking() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) async {
      await _checkDailyReset();
      await _checkAndFireAlarm();
    });
    // Cek langsung saat mulai
    _checkDailyReset();
    _checkAndFireAlarm();
  }

  Future<void> _checkDailyReset() async {
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if (_lastResetDate != today) {
      _alreadyAlerted.clear();
      _lastResetDate = today;
      await MedicineScheduleService.resetAllTaken();
      debugPrint('🔄 Daily reset: $_lastResetDate');
    }
  }

  Future<void> _checkAndFireAlarm() async {
    try {
      final schedules = await MedicineScheduleService.getSchedules();
      if (schedules.isEmpty) return;

      final now = DateTime.now();
      final currentMinutes = now.hour * 60 + now.minute;

      for (final schedule in schedules) {
        if (schedule.isTaken) continue;
        if (_alreadyAlerted.contains(schedule.id)) continue;

        final scheduleMinutes = _timeToMinutes(schedule.time);
        final diff = currentMinutes - scheduleMinutes;

        if (diff >= 0 && diff <= 2) {
          _alreadyAlerted.add(schedule.id);
          debugPrint('🚨 ALARM DIPICU: ${schedule.label} (${schedule.time})');

          // Bangunkan layar dan buka aplikasi ke depan
          FlutterForegroundTask.wakeUpScreen();
          FlutterForegroundTask.launchApp();

          // Kirim data ke main isolate untuk buka AlarmScreen
          FlutterForegroundTask.sendDataToMain({
            'action': 'show_alarm',
            'id': schedule.id,
            'name': schedule.label,
            'time': schedule.time,
            'type': schedule.type,
          });

          break; // Satu alarm per sesi
        }
      }
    } catch (e) {
      debugPrint('AlarmTaskHandler error: $e');
    }
  }

  int _timeToMinutes(String timeStr) {
    if (timeStr.isEmpty) return -1;
    final parts = timeStr.trim().split(' ');
    if (parts.length != 2) return -1;
    final tp = parts[0].split(':');
    if (tp.length != 2) return -1;
    int h = int.tryParse(tp[0]) ?? 0;
    final int m = int.tryParse(tp[1]) ?? 0;
    if (parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
    if (parts[1].toUpperCase() == 'AM' && h == 12) h = 0;
    return h * 60 + m;
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // Tidak dipakai karena sudah pakai Timer internal
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    _timer?.cancel();
    debugPrint('⏰ AlarmBackgroundService stopped');
  }

  @override
  void onReceiveData(Object data) {}

  @override
  void onNotificationButtonPressed(String id) {}

  @override
  void onNotificationDismissed() {}
}

// ===== SERVICE API (dipanggil dari widget) =====
class AlarmBackgroundService {
  static ReceivePort? _receivePort;

  /// Inisialisasi foreground task — panggil di main()
  static void initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'alarm_foreground_service',
        channelName: 'StrokeSense Alarm Service',
        channelDescription: 'Memantau waktu minum obat Anda',
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(60000), // 60000 = 1 menit
        autoRunOnBoot: true,
        autoRunOnMyPackageReplaced: true,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  /// Mulai service alarm background. Panggil sekali setelah login/app start.
  static Future<void> start() async {
    // Minta izin
    final perm = await FlutterForegroundTask.checkNotificationPermission();
    if (perm != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    if (await FlutterForegroundTask.isRunningService) return;

    await FlutterForegroundTask.startService(
      serviceId: 256,
      notificationTitle: 'StrokeSense Aktif',
      notificationText: 'Memantau jadwal minum obat...',
      callback: startAlarmTaskCallback,
    );

    debugPrint('✅ AlarmBackgroundService started');
  }

  /// Stop service
  static Future<void> stop() async {
    await FlutterForegroundTask.stopService();
    debugPrint('⏹️ AlarmBackgroundService stopped');
  }

  static Function(Map<String, dynamic>)? _onAlarmCallback;

  /// Daftarkan handler untuk menerima data dari background isolate.
  /// Panggil di initState() widget utama (navbar/home).
  static void registerReceivePort(
      {required Function(Map<String, dynamic>) onAlarm}) {
    _onAlarmCallback = onAlarm;
    FlutterForegroundTask.addTaskDataCallback(_onReceiveTaskData);
  }

  static void _onReceiveTaskData(Object data) {
    if (data is Map && data['action'] == 'show_alarm') {
      _onAlarmCallback?.call(Map<String, dynamic>.from(data));
    }
  }

  static void dispose() {
    FlutterForegroundTask.removeTaskDataCallback(_onReceiveTaskData);
    _onAlarmCallback = null;
  }
}
