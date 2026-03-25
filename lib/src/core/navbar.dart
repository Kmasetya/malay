import 'package:flutter/material.dart';
import 'package:lomba/src/pages/home/home.dart';
import 'package:lomba/src/pages/lokasi/lokasi.dart';
import 'package:lomba/src/pages/history/history.dart';
import 'package:lomba/src/pages/profil/profil.dart';
import 'package:lomba/src/pages/scan/scan.dart';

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
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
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
              _buildNavItem(icon: Icons.sync_rounded, index: 2),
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

    return GestureDetector(
      onTap: () => _onItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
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
