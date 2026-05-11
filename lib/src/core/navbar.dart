import 'package:flutter/material.dart';
import 'package:lomba/src/pages/home/home.dart';
import 'package:lomba/src/pages/lokasi/lokasi.dart';
import 'package:lomba/src/pages/history/history.dart';
import 'package:lomba/src/pages/profil/profil.dart';
import 'package:lomba/src/pages/scan/scan.dart';
import 'package:lomba/src/pages/alarm/alarm_screen.dart';
import 'package:lomba/src/core/alarm_background_service.dart';
import 'package:lomba/src/core/tutorial_overlay.dart';
import 'package:lomba/src/core/tutorial_keys.dart';

/// Widget navbar utama yang membungkus semua halaman utama aplikasi.
/// Index 2 (Scan) dibuka sebagai full-screen page tanpa navbar.
class CustomNavbar extends StatefulWidget {
  const CustomNavbar({super.key});

  @override
  State<CustomNavbar> createState() => _CustomNavbarState();
}

class _CustomNavbarState extends State<CustomNavbar> {
  int _selectedIndex = 0;

  // Halaman-halaman yang ditampilkan sesuai index navbar
  final List<Widget> _pages = [
    const HomePage(),    // index 0 - Dashboard
    const LokasiPage(),  // index 1 - Lokasi
    const ScanPage(),    // index 2 - Scan (dibuka full-screen, bukan tab)
    const HistoryPage(), // index 3 - Riwayat
    const ProfilPage(),  // index 4 - Profil
  ];

  @override
  void initState() {
    super.initState();
    
    // Tampilkan tutorial navbar (hanya muncul pertama kali)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        TutorialOverlay.showMultiStepTutorial(
          context: context,
          pageKey: 'unified_onboarding',
          steps: [
            TutorialStep(
              targetKey: TutorialKeys.headerKey,
              title: '👋 Selamat Datang!',
              description: 'Ini adalah halaman utama Health Overview. Di sini Anda bisa melihat ringkasan kesehatan harian Anda secara lengkap.',
              icon: Icons.dashboard_rounded,
              iconColor: const Color(0xFF67B5C6),
            ),
            TutorialStep(
              targetKey: TutorialKeys.notifKey,
              title: '🔔 Notifikasi',
              description: 'Ketuk ikon ini untuk melihat semua notifikasi terbaru, termasuk pengingat minum obat dan info kesehatan penting lainnya.',
              icon: Icons.notifications_rounded,
              iconColor: const Color(0xFFFF9B57),
            ),
            TutorialStep(
              targetKey: TutorialKeys.medicationKey,
              title: '💊 Monitor Kesehatan',
              description: 'Bagian ini menampilkan data kesehatan real-time Anda: Saturasi Oksigen, Detak Jantung, dan Tekanan Darah. Geser ke samping untuk melihat semuanya.',
              icon: Icons.favorite_rounded,
              iconColor: const Color(0xFFEF5350),
            ),
            TutorialStep(
              targetKey: TutorialKeys.handGripKey,
              title: '💪 Kekuatan Genggaman',
              description: 'Pantau kekuatan genggaman tangan kiri dan kanan Anda. Pilih bulan di bagian atas untuk melihat riwayat per bulan.',
              icon: Icons.fitness_center_rounded,
              iconColor: const Color(0xFFFF9800),
            ),
            TutorialStep(
              targetKey: TutorialKeys.reminderKey,
              title: '⏰ Pengingat Obat',
              description: 'Daftar jadwal minum obat Anda hari ini. Ketuk tombol untuk menandai obat yang sudah diminum agar jadwal tetap terpantau.',
              icon: Icons.medication_rounded,
              iconColor: const Color(0xFF42A5F5),
            ),
            TutorialStep(
              targetKey: TutorialKeys.navDashboardKey,
              title: 'Dashboard Utama',
              description: 'Di sinilah pusat ringkasan untuk memantau rutinitas harian Anda.',
              icon: Icons.dashboard_rounded,
              iconColor: const Color(0xFF4CAF50),
            ),
            TutorialStep(
              targetKey: TutorialKeys.navLokasiKey,
              title: 'Cari Faskes Terdekat',
              description: 'Cari rumah sakit, klinik, atau apotek di sekitar Anda secara langsung.',
              icon: Icons.location_on_outlined,
              iconColor: const Color(0xFFE53935),
            ),
            TutorialStep(
              targetKey: TutorialKeys.navScanKey,
              title: 'Scan Biometric Wajah',
              description: 'Fitur pemindai kamera untuk mendeteksi indikasi/asimetri (symptom stroke) pada wajah Anda.',
              icon: Icons.camera_alt_rounded,
              iconColor: const Color(0xFF1565C0),
            ),
            TutorialStep(
              targetKey: TutorialKeys.navRiwayatKey,
              title: 'Jadwal & Catatan',
              description: 'Anda bisa melihat jadwal alarm minum obat dan menyimpan catatan medis di halaman ini.',
              icon: Icons.assignment_outlined,
              iconColor: const Color(0xFFFF9800),
            ),
            TutorialStep(
              targetKey: TutorialKeys.navProfilKey,
              title: 'Profil Anda',
              description: 'Kelola data diri, info kesehatan dasar, preferensi, dan setelan akun.',
              icon: Icons.person_outline_rounded,
              iconColor: const Color(0xFF9C27B0),
            ),
          ],
        );
      }
    });

    // Start background alarm service
    AlarmBackgroundService.start();

    // Listen alarm dari background isolate → buka AlarmScreen full-screen
    AlarmBackgroundService.registerReceivePort(
      onAlarm: (data) {
        if (!mounted) return;
        AlarmScreen.show(
          context: context,
          scheduleId: data['id'] as String,
          scheduleName: data['name'] as String,
          scheduleTime: data['time'] as String,
          scheduleType: data['type'] as String,
        );
      },
    );
  }

  void _onItemTapped(int index) {
    // Index 2 (Scan) dibuka sebagai full-screen tanpa navbar
    if (index == 2) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ScanPage()),
      );
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    AlarmBackgroundService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Daftar halaman - kita buat baru untuk index tertentu agar refresh data
    Widget getPage(int index) {
      switch (index) {
        case 0: return const HomePage();
        case 1: return const LokasiPage();
        case 3: return const HistoryPage(); // Dibuat baru agar initState dipanggil
        case 4: return const ProfilPage();
        default: return const HomePage();
      }
    }

    return Scaffold(
      body: getPage(_selectedIndex),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  // ==================== BOTTOM NAV BAR ====================

  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(icon: Icons.dashboard_rounded, index: 0),
              _buildNavItem(icon: Icons.location_on_outlined, index: 1),
              _buildNavItem(icon: Icons.camera_alt_rounded, index: 2),
              _buildNavItem(icon: Icons.assignment_outlined, index: 3),
              _buildNavItem(icon: Icons.person_outline_rounded, index: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({required IconData icon, required int index}) {
    final bool isSelected = _selectedIndex == index;

    GlobalKey getKeyForIndex(int idx) {
      switch (idx) {
        case 0: return TutorialKeys.navDashboardKey;
        case 1: return TutorialKeys.navLokasiKey;
        case 2: return TutorialKeys.navScanKey;
        case 3: return TutorialKeys.navRiwayatKey;
        case 4: return TutorialKeys.navProfilKey;
        default: return GlobalKey();
      }
    }

    return GestureDetector(
      onTap: () => _onItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        key: getKeyForIndex(index), // <-- KUNCI SPOTLIGHT UNIFIED
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2D2D2D) : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.white : const Color(0xFFB0B0B0),
          size: 24,
        ),
      ),
    );
  }
}
