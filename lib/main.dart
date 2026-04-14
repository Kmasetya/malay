import 'package:flutter/material.dart';
import 'package:lomba/src/core/navbar.dart';
import 'package:lomba/src/core/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inisialisasi notifikasi lokal
  await NotificationService.init();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lomba App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF67B5C6)),
        useMaterial3: true,
      ),
      home: const CustomNavbar(),
    );
  }
}
