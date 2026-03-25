import 'package:flutter/material.dart';

class NotifkasiPage extends StatefulWidget {
  const NotifkasiPage({super.key});

  @override
  State<NotifkasiPage> createState() => _NotifkasiPageState();
}

class _NotifkasiPageState extends State<NotifkasiPage> {
  final List<_NotifItem> _notifications = [
    _NotifItem(
      icon: Icons.favorite_rounded,
      iconColor: const Color(0xFFEF5350),
      iconBg: const Color(0xFFFFE0E0),
      title: 'Detak Jantung Tidak Normal',
      body: 'Heart rate Anda terdeteksi 112 Bpm. Harap istirahat sejenak.',
      time: '08:32',
      isRead: false,
      isToday: true,
    ),
    _NotifItem(
      icon: Icons.medication_rounded,
      iconColor: const Color(0xFF42A5F5),
      iconBg: const Color(0xFFE3F2FD),
      title: 'Pengingat Minum Obat',
      body: 'Waktunya minum obat pagi Anda. Jangan sampai terlewat!',
      time: '07:00',
      isRead: false,
      isToday: true,
    ),
    _NotifItem(
      icon: Icons.fitness_center_rounded,
      iconColor: const Color(0xFFFF9B57),
      iconBg: const Color(0xFFFFF0E6),
      title: 'Hasil Hand Grip Strength',
      body: 'Data kekuatan genggaman tangan Anda telah diperbarui.',
      time: '06:15',
      isRead: true,
      isToday: true,
    ),
    _NotifItem(
      icon: Icons.water_drop_rounded,
      iconColor: const Color(0xFF42A5F5),
      iconBg: const Color(0xFFE3F2FD),
      title: 'Tekanan Darah Normal',
      body: 'Tekanan darah Anda 102/72 mmHg. Tetap jaga pola hidup sehat.',
      time: 'Kemarin',
      isRead: true,
      isToday: false,
    ),
    _NotifItem(
      icon: Icons.location_on_rounded,
      iconColor: const Color(0xFF66BB6A),
      iconBg: const Color(0xFFE8F5E9),
      title: 'Klinik Terdekat Ditemukan',
      body: 'Ada 3 klinik dalam radius 2 km dari lokasi Anda.',
      time: 'Kemarin',
      isRead: true,
      isToday: false,
    ),
    _NotifItem(
      icon: Icons.history_rounded,
      iconColor: const Color(0xFF9C27B0),
      iconBg: const Color(0xFFF3E5F5),
      title: 'Laporan Mingguan Siap',
      body: 'Laporan kesehatan minggu ini telah tersedia. Tap untuk melihat.',
      time: '2 hari lalu',
      isRead: true,
      isToday: false,
    ),
  ];

  int get _unreadCount => _notifications.where((n) => !n.isRead).length;

  void _markAllRead() {
    setState(() {
      for (final n in _notifications) {
        n.isRead = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = _notifications.where((n) => n.isToday).toList();
    final earlier = _notifications.where((n) => !n.isToday).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: SafeArea(
        child: Column(
          children: [
            // ===== HEADER =====
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFE8E8E8),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 16,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Notifikasi',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2D2D2D),
                          ),
                        ),
                        if (_unreadCount > 0)
                          Text(
                            '$_unreadCount pesan belum dibaca',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF9E9E9E),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_unreadCount > 0)
                    GestureDetector(
                      onTap: _markAllRead,
                      child: const Text(
                        'Tandai semua',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFFF9B57),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // ===== LIST =====
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  if (today.isNotEmpty) ...[
                    _buildSectionLabel('Hari Ini'),
                    const SizedBox(height: 8),
                    ...today.map((n) => _buildNotifCard(n)),
                    const SizedBox(height: 16),
                  ],
                  if (earlier.isNotEmpty) ...[
                    _buildSectionLabel('Sebelumnya'),
                    const SizedBox(height: 8),
                    ...earlier.map((n) => _buildNotifCard(n)),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Color(0xFF9E9E9E),
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildNotifCard(_NotifItem item) {
    return GestureDetector(
      onTap: () => setState(() => item.isRead = true),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead ? Colors.white : const Color(0xFFFFF7F2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: item.isRead
                ? const Color(0xFFF0F0F0)
                : const Color(0xFFFFD9B5),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: item.iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, color: item.iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: item.isRead
                                ? FontWeight.w500
                                : FontWeight.w700,
                            color: const Color(0xFF2D2D2D),
                          ),
                        ),
                      ),
                      Text(
                        item.time,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFBDBDBD),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF757575),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            if (!item.isRead) ...[
              const SizedBox(width: 8),
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 4),
                decoration: const BoxDecoration(
                  color: Color(0xFFFF9B57),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotifItem {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String body;
  final String time;
  bool isRead;
  final bool isToday;

  _NotifItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.body,
    required this.time,
    required this.isRead,
    required this.isToday,
  });
}
