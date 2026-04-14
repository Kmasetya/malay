import 'package:flutter/material.dart';
import 'package:lomba/src/pages/obat/obat.dart';
import 'package:lomba/src/pages/profil/ubah_profil.dart';
import 'package:lomba/src/pages/obat/minum.dart';
import 'package:lomba/src/core/database_helper.dart';
import 'package:lomba/src/core/tutorial_overlay.dart';
import 'dart:convert';


class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  String _fullName = "Kama";
  String _location = "United States, 45 New Avenue, New York";
  String? _profileImageBase64;

  @override
  void initState() {
    super.initState();
    _loadProfile();

    // Tampilkan tutorial pop-up (hanya muncul pertama kali)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        TutorialOverlay.showPageTutorial(
          context: context,
          pageKey: 'profil',
          title: 'Pengaturan & Profil',
          description:
              'Di halaman Profil, Anda dapat mengubah data diri serta mengatur jadwal Pengingat Minum Air dan Pengingat Minum Obat agar tidak terlewat!',
          icon: Icons.person_outline_rounded,
          iconColor: const Color(0xFF67B5C6),
        );
      }
    });
  }

  Future<void> _loadProfile() async {
    final profile = await DatabaseHelper.instance.getProfile();
    setState(() {
      _fullName = profile.fullName;
      _location = "${profile.country}, ${profile.address}";
      _profileImageBase64 = (profile.profileImage == null || profile.profileImage!.isEmpty)
          ? null
          : profile.profileImage;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        color: const Color(0xFFF5F5F5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),

            /// Title
            const Center(
              child: Text(
                "Profile",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 30),

            /// Profile Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 45,
                        backgroundImage: _profileImageBase64 != null
                            ? MemoryImage(base64Decode(_profileImageBase64!)) as ImageProvider
                            : const AssetImage("assets/profile.jpg"),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _fullName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _location,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
            const Divider(),

            _menuItem(
              context: context,
              icon: Icons.person_outline,
              title: "Profile information",
              subtitle: "Manage account details",
              onTap: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const UbahProfilPage(),
                  ),
                );
                
                // Jika dari Edit Profil dikembalikan nilai true (data tersimpan)
                if (result == true) {
                  _loadProfile();
                }
              },
            ),

            const Divider(),

            _menuItem(
              context: context,
              icon: Icons.badge_outlined,
              title: "Atur Jadwal",
              subtitle: "Tambahkan jadwal minum obat",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ObatPage()),
                );
              },
            ),
            const Divider(),

            /*
            _menuItem(
              context: context,
              icon: Icons.badge_outlined,
              title: "Atur Minum",
              subtitle: "Minum obat secara rutin",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => MinumPage()),
                );
              },
            ),
            */

            const Divider(),
          ],
        ),
      ),
    );
  }

  Widget _menuItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.grey.shade200,
        child: Icon(icon, color: Colors.black54),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
