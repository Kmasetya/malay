import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lomba/src/core/alarm_background_service.dart';
import 'package:lomba/src/core/navbar.dart';
import 'package:lomba/src/core/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Background services hanya untuk Mobile (bukan Web)
  if (!kIsWeb) {
    FlutterForegroundTask.initCommunicationPort();
    AlarmBackgroundService.initForegroundTask();
    await NotificationService.init();
  }

  // Inisialisasi Supabase
  await Supabase.initialize(
    url: 'https://xwpvytyysrhjmrhawvet.supabase.co',
    anonKey: 'sb_publishable_OjVA98e6eWWV9s8lKSCplw_rN66oviT',
  );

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
      home: kIsWeb 
          ? const CustomNavbar() 
          : const WithForegroundTask(child: CustomNavbar()),
    );
  }
}
