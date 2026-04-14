import 'package:flutter/material.dart';
import 'package:lomba/src/core/database_helper.dart';
import 'package:lomba/src/models/scan_result_model.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<ScanResultModel> _scanResults = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final results = await DatabaseHelper.instance.getScanResults();
    if (mounted) {
      setState(() {
        _scanResults = results;
        _isLoading = false;
      });
    }
  }

  /// Group scan results by date
  Map<String, List<ScanResultModel>> _groupByDate(List<ScanResultModel> results) {
    final Map<String, List<ScanResultModel>> grouped = {};
    for (final r in results) {
      final date = r.createdAt.length >= 10 ? r.createdAt.substring(0, 10) : r.createdAt;
      grouped.putIfAbsent(date, () => []).add(r);
    }
    return grouped;
  }

  String _formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      final months = [
        '', 'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
        'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
      ];
      return '${dt.day} ${months[dt.month]}';
    } catch (_) {
      return isoDate;
    }
  }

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

            // ===== CONTENT =====
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _scanResults.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.history, size: 64, color: Color(0xFFCCCCCC)),
                              SizedBox(height: 12),
                              Text(
                                'Belum ada riwayat scan',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Color(0xFF9E9E9E),
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadData,
                          child: _buildScanHistoryList(),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanHistoryList() {
    final grouped = _groupByDate(_scanResults);
    final dates = grouped.keys.toList();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < dates.length; i++) ...[
            _buildDateHeader(_formatDate(dates[i])),
            const SizedBox(height: 12),
            for (final scan in grouped[dates[i]]!) ...[
              _buildScanCard(scan),
              const SizedBox(height: 12),
            ],
            if (i < dates.length - 1) const SizedBox(height: 16),
          ],
          const SizedBox(height: 20),
        ],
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

  // ===== SCAN RESULT CARD =====
  Widget _buildScanCard(ScanResultModel scan) {
    final bool isDroop = scan.facialDroop;
    final Color cardBg = isDroop ? const Color(0xFFFFF0E6) : const Color(0xFFE8F5E9);
    final Color statusBg = isDroop ? const Color(0xFFFF9800) : const Color(0xFF4CAF50);
    final String statusText = isDroop ? 'Perhatian' : 'Normal';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF2D2D2D),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Face Scan',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Value + Status badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                scan.asimetryScore.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2D2D2D),
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text(
                  '°',
                  style: TextStyle(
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
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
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
            'Kemiringan wajah: ${scan.asimetryScore.toStringAsFixed(1)}° — ${scan.mouthStatus}',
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
