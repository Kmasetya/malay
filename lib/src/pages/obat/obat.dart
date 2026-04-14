import 'package:flutter/material.dart';
import 'package:lomba/src/pages/obat/jadwal_alarm.dart';

class ObatPage extends StatelessWidget {
  const ObatPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> daftarObat = [
      {'label': '1 Kali Sehari', 'frekuensi': 1, 'interval': '24 jam sekali'},
      {'label': '2 Kali Sehari', 'frekuensi': 2, 'interval': 'Setiap 12 jam sekali'},
      {'label': '3 Kali Sehari', 'frekuensi': 3, 'interval': 'Setiap 8 jam sekali'},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F5F5),
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.arrow_back,
              color: Color(0xFF2D2D2D),
              size: 20,
            ),
          ),
        ),
        centerTitle: true,
        title: const Text(
          'Daftar Obat',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
      ),
      body: Column(
        children: [
          const Divider(height: 1, thickness: 1, color: Color(0xFFE0E0E0)),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount: daftarObat.length,
              separatorBuilder: (context, index) => const Divider(
                height: 1,
                thickness: 1,
                color: Color(0xFFE0E0E0),
              ),
              itemBuilder: (context, index) {
                final obat = daftarObat[index];
                return _ObatListItem(
                  label: obat['label'],
                  frekuensi: obat['frekuensi'],
                  interval: obat['interval'],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ObatListItem extends StatelessWidget {
  final String label;
  final int frekuensi;
  final String interval;

  const _ObatListItem({required this.label, required this.frekuensi, required this.interval});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => JadwalAlarmPage(
              title: 'Alarm',
              label: label,
              type: 'obat',
              frekuensi: frekuensi,
            ),
          ),
        );
      },
      child: Container(
        color: const Color(0xFFF5F5F5),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Row(
          children: [
            // Ikon pil
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE0E0E0), width: 1),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Ikon pil custom menggunakan Transform
                  Transform.rotate(
                    angle: -0.785398, // -45 derajat
                    child: Container(
                      width: 26,
                      height: 12,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF2D2D2D),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Color(0xFF2D2D2D),
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(6),
                                  bottomLeft: Radius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.only(
                                  topRight: Radius.circular(6),
                                  bottomRight: Radius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            // Teks
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    interval,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF9E9E9E)),
                  ),
                ],
              ),
            ),
            // Panah kanan
            const Icon(Icons.chevron_right, color: Color(0xFF9E9E9E), size: 22),
          ],
        ),
      ),
    );
  }
}
