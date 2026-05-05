import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:lomba/src/core/alarm_background_service.dart';
import 'package:lomba/src/core/navbar.dart';
import 'package:lomba/src/core/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize port for communication between TaskHandler and UI.
  FlutterForegroundTask.initCommunicationPort();

  // Init foreground task (SEBELUM runApp)
  AlarmBackgroundService.initForegroundTask();

  // Inisialisasi notifikasi lokal (untuk permission saja)
  await NotificationService.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StrokeSense',
      debugShowCheckedModeBanner: false,
      navigatorKey: NotificationService.navigatorKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF67B5C6)),
        useMaterial3: true,
      ),
      home: const WithForegroundTask(child: CustomNavbar()),
    );
  }
}
