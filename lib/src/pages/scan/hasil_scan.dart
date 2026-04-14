import 'package:flutter/material.dart';
import 'dart:io';
import 'package:lomba/src/core/database_helper.dart';
import 'package:lomba/src/models/scan_result_model.dart';

class HasilScanPage extends StatefulWidget {
  final String? imagePath;
  final double? asimetryScore;
  final bool? facialDroop;
  final String? mouthStatus;

  const HasilScanPage({
    super.key,
    this.imagePath,
    this.asimetryScore,
    this.facialDroop,
    this.mouthStatus,
  });

  @override
  State<HasilScanPage> createState() => _HasilScanPageState();
}

class _HasilScanPageState extends State<HasilScanPage> {
  @override
  void initState() {
    super.initState();
    _saveScanResult();
  }

  Future<void> _saveScanResult() async {
    await DatabaseHelper.instance.insertScanResult(
      ScanResultModel(
        imagePath: widget.imagePath,
        asimetryScore: widget.asimetryScore ?? 0.0,
        facialDroop: widget.facialDroop ?? false,
        mouthStatus: widget.mouthStatus ?? '',
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFF67B5C6,
      ), // Warna biru background sesuai design
      body: Stack(
        children: [
          // 1. Gambar Hasil Scan
          SizedBox.expand(
            child: widget.imagePath != null
                ? (widget.imagePath!.startsWith('http') ||
                          widget.imagePath!.startsWith('blob'))
                      ? Image.network(widget.imagePath!, fit: BoxFit.cover)
                      : Image.file(File(widget.imagePath!), fit: BoxFit.cover)
                : Image.network(
                    'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?q=80&w=1287&auto=format&fit=crop',
                    fit: BoxFit.cover,
                  ),
          ),

          // 2. Overlay AppBar dan Bottom Sheet
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top App Bar Area
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Color(0xFF1A1A1A),
                            size: 20,
                          ),
                        ),
                      ),
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Hasil Scan',
                            style: TextStyle(
                              color: Color(0xFF1A1A1A),
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 42), // Balance untuk text di tengah
                    ],
                  ),
                ),

                // Bottom Sheet Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(40),
                      topRight: Radius.circular(40),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header Card
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Hasil Scan',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF666666),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              widget.mouthStatus ?? 'normal mouth structure',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Score Cards Row
                      Row(
                        children: [
                          // Left Card: Score Asimetry
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2D2D2D),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Kemiringan Muka',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        widget.asimetryScore != null
                                            ? widget.asimetryScore!.toStringAsFixed(1)
                                            : '0.0',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Text(
                                        '°', // Simbol derajat
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_upward,
                                        color: Colors.red[400],
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),

                          // Right Card: Muka Terdeteksi
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2D2D2D),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Muka Terdeteksi',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    (widget.mouthStatus != 'no face detected' && widget.mouthStatus != 'web not supported') ? 'True' : 'False',
                                    style: TextStyle(
                                      color: (widget.mouthStatus != 'no face detected' && widget.mouthStatus != 'web not supported')
                                          ? Colors.green
                                          : Colors.red,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      GestureDetector(
                        onTap: () {
                          // Karena CustomNavbar adalah root (home) dari aplikasi,
                          // kita cukup pop semua route di atasnya sampai kembali ke root.
                          Navigator.popUntil(context, (route) => route.isFirst);
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2D2D2D),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Column(
                            children: [
                              Text(
                                'recommended actions',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Click here',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Bottom spacing untuk safe area style
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
