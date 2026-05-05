import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:lomba/src/core/medicine_schedule_service.dart';

/// Service untuk menjadwalkan notifikasi lokal yang berjalan meski app di-close.
/// Setiap jadwal obat akan mendapat notifikasi harian pada jam yang ditentukan.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// NavigatorKey global untuk navigasi dari luar widget tree
  static final navigatorKey = GlobalKey<NavigatorState>();

  /// Callback yang dipanggil saat notifikasi di-tap (didaftarkan dari main.dart)
  static void Function(NotificationResponse)? onNotificationTapCallback;

  static bool _initialized = false;

  /// Inisialisasi plugin notifikasi. Panggil sekali di main().
  static Future<void> init() async {
    if (_initialized) return;

    // Inisialisasi timezone
    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Request permission di Android 13+
    await _requestPermissions();

    _initialized = true;
    debugPrint('NotificationService initialized');
  }

  static Future<void> _requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      await android.requestNotificationsPermission();
      await android.requestExactAlarmsPermission();
      await android.requestFullScreenIntentPermission();
    }

    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      await ios.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  static void _onNotificationTap(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    onNotificationTapCallback?.call(response);
  }

  /// Jadwalkan notifikasi harian pada jam tertentu.
  /// [id] harus unik per notifikasi.
  static Future<void> scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String? payload,
  }) async {
    if (!_initialized) await init();

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // Jika waktu sudah lewat hari ini, jadwalkan untuk besok
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    const androidDetails = AndroidNotificationDetails(
      'medicine_alarm_channel',
      'Pengingat Obat',
      channelDescription: 'Notifikasi pengingat minum obat',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      styleInformation: BigTextStyleInformation(''),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // Repeat daily
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload ?? 'medicine_$id',
    );

    debugPrint('Notifikasi dijadwalkan: id=$id, jam=$hour:$minute');
  }

  /// Batalkan notifikasi berdasarkan ID
  static Future<void> cancelNotification(int id) async {
    await _plugin.cancel(id);
    debugPrint('Notifikasi dibatalkan: id=$id');
  }

  /// Batalkan semua notifikasi
  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
    debugPrint('Semua notifikasi dibatalkan');
  }

  /// Parse time string "7:00 AM" ke hour (24h) dan minute
  static ({int hour, int minute}) parseTime(String timeStr) {
    final parts = timeStr.trim().split(' ');
    if (parts.length != 2) return (hour: 0, minute: 0);
    final timeParts = parts[0].split(':');
    if (timeParts.length != 2) return (hour: 0, minute: 0);

    int h = int.tryParse(timeParts[0]) ?? 0;
    final int m = int.tryParse(timeParts[1]) ?? 0;

    if (parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
    if (parts[1].toUpperCase() == 'AM' && h == 12) h = 0;

    return (hour: h, minute: m);
  }

  /// Generate notification ID dari schedule ID string
  static int _generateNotifId(String scheduleId) {
    return scheduleId.hashCode.abs() % 100000;
  }

  /// Jadwalkan notifikasi untuk satu jadwal obat
  static Future<void> scheduleForMedicine(MedicineSchedule schedule) async {
    final time = parseTime(schedule.time);
    final notifId = _generateNotifId(schedule.id);

    final isMinumType = schedule.type == 'minum';
    final title = isMinumType
        ? '💧 Waktunya Minum!'
        : '💊 Waktunya Minum Obat!';
    final body = '${schedule.label} - ${schedule.time}\n'
        'Jangan sampai terlewat, segera minum ${isMinumType ? "sesuai jadwal" : "obat"} Anda.';

    // Payload: "alarm|scheduleId|name|time|type" untuk membuka AlarmScreen
    final payload = 'alarm|${schedule.id}|${schedule.label}|${schedule.time}|${schedule.type}';

    await scheduleDailyNotification(
      id: notifId,
      title: title,
      body: body,
      hour: time.hour,
      minute: time.minute,
      payload: payload,
    );
  }

  /// Batalkan notifikasi untuk satu jadwal obat
  static Future<void> cancelForMedicine(String scheduleId) async {
    final notifId = _generateNotifId(scheduleId);
    await cancelNotification(notifId);
  }

  /// Jadwalkan ulang semua notifikasi dari semua jadwal yang tersimpan
  static Future<void> rescheduleAll() async {
    await cancelAll();
    final schedules = await MedicineScheduleService.getSchedules();
    for (final schedule in schedules) {
      await scheduleForMedicine(schedule);
    }
    debugPrint('Reschedule all: ${schedules.length} notifikasi dijadwalkan');
  }
}
