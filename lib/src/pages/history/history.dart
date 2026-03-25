import 'package:flutter/material.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      body: SafeArea(
        child: Column(
          children: [
            // ===== HEADER (FIXED) =====
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  const Text(
                    'History',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2D2D2D),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFE8E8E8),
                        width: 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: Color(0xFF2D2D2D),
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),

            // ===== SCROLLABLE CONTENT =====
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ===== 17 DESEMBER =====
                    _buildDateHeader('17 Desember'),
                    const SizedBox(height: 12),
                    _buildHistoryCard(
                      label: 'Oxygen Saturation',
                      labelColor: const Color(0xFFFFF0E6),
                      labelBgColor: const Color(0xFFFF9800),
                      value: '95',
                      unit: '%',
                      status: 'Normal',
                      description:
                          'Kadar oksigen Anda berada dalam rentang normal. Pertahankan gaya hidup sehat untuk menjaga kondisi ini tetap stabil.',
                      cardBgColor: const Color(0xFFFFF5ED),
                    ),
                    const SizedBox(height: 12),
                    _buildHistoryCard(
                      label: 'Heart Rate',
                      labelColor: Colors.white,
                      labelBgColor: const Color(0xFFEF5350),
                      value: '98',
                      unit: 'Bpm',
                      status: 'Normal',
                      description:
                          'Denyut jantung Anda berada dalam rentang normal. Pertahankan gaya hidup sehat untuk menjaga kondisi ini tetap stabil.',
                      cardBgColor: const Color(0xFFFFF5ED),
                    ),
                    const SizedBox(height: 28),

                    // ===== 16 DESEMBER =====
                    _buildDateHeader('16 Desember'),
                    const SizedBox(height: 12),
                    _buildHistoryCard(
                      label: 'Oxygen Saturation',
                      labelColor: const Color(0xFFFFF0E6),
                      labelBgColor: const Color(0xFFFF9800),
                      value: '95',
                      unit: '%',
                      status: 'Normal',
                      description:
                          'Kadar oksigen Anda berada dalam rentang normal. Pertahankan gaya hidup sehat untuk menjaga kondisi ini tetap stabil.',
                      cardBgColor: const Color(0xFFFFF5ED),
                    ),
                    const SizedBox(height: 12),
                    _buildHistoryCard(
                      label: 'Heart Rate',
                      labelColor: Colors.white,
                      labelBgColor: const Color(0xFFEF5350),
                      value: '98',
                      unit: 'Bpm',
                      status: 'Normal',
                      description:
                          'Denyut jantung Anda berada dalam rentang normal. Pertahankan gaya hidup sehat untuk menjaga kondisi ini tetap stabil.',
                      cardBgColor: const Color(0xFFFFF5ED),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ===== DATE HEADER =====
  Widget _buildDateHeader(String date) {
    return Text(
      date,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Color(0xFF2D2D2D),
      ),
    );
  }

  // ===== HISTORY CARD =====
  Widget _buildHistoryCard({
    required String label,
    required Color labelColor,
    required Color labelBgColor,
    required String value,
    required String unit,
    required String status,
    required String description,
    required Color cardBgColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: labelBgColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: labelColor,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Value + Unit + Status badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Description
          Text(
            description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFF5A5A5A),
            ),
          ),
        ],
      ),
    );
  }
}
