import 'package:flutter/material.dart';
import 'package:lomba/src/core/database_helper.dart';
import 'package:lomba/src/models/scan_result_model.dart';
import 'package:lomba/src/models/health_record_model.dart';
import 'package:lomba/src/core/iot_service.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<ScanResultModel> _scanResults = [];
  List<HealthRecordModel> _healthRecords = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    IoTService.instance.addListener(_onIoTUpdate);
  }

  @override
  void dispose() {
    IoTService.instance.removeListener(_onIoTUpdate);
    super.dispose();
  }

  void _onIoTUpdate() {
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadData();
        }
      });
    }
  }

  Future<void> _loadData() async {
    final scanResults = await DatabaseHelper.instance.getScanResults();
    final healthRecords = await DatabaseHelper.instance.getHealthRecords();

    if (mounted) {
      setState(() {
        _scanResults = scanResults;
        _healthRecords = healthRecords;
        _isLoading = false;
      });
    }
  }

  /// Group all items by date
  Map<String, List<dynamic>> _groupByDate() {
    final Map<String, List<dynamic>> grouped = {};

    // Add scan results
    for (final r in _scanResults) {
      final date = r.createdAt.length >= 10
          ? r.createdAt.substring(0, 10)
          : r.createdAt;
      grouped.putIfAbsent(date, () => []).add(r);
    }

    // Add health records
    for (final r in _healthRecords) {
      final date = r.recordDate.length >= 10
          ? r.recordDate.substring(0, 10)
          : r.recordDate;
      grouped.putIfAbsent(date, () => []).add(r);
    }

    // Sort items within each date by time (latest first)
    for (final date in grouped.keys) {
      grouped[date]!.sort((a, b) {
        String timeA = (a is ScanResultModel)
            ? a.createdAt
            : (a as HealthRecordModel).recordDate;
        String timeB = (b is ScanResultModel)
            ? b.createdAt
            : (b as HealthRecordModel).recordDate;
        return timeB.compareTo(timeA); // Terbaru di atas (DESC)
      });
    }

    return grouped;
  }

  String _formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      final months = [
        '',
        'Januari',
        'Februari',
        'Maret',
        'April',
        'Mei',
        'Juni',
        'Juli',
        'Agustus',
        'September',
        'Oktober',
        'November',
        'Desember',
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
                  : (_scanResults.isEmpty && _healthRecords.isEmpty)
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history,
                            size: 64,
                            color: Color(0xFFCCCCCC),
                          ),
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
    final grouped = _groupByDate();
    // Sort dates latest first
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: dates.length,
      itemBuilder: (context, index) {
        final date = dates[index];
        final items = grouped[date]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            _buildDateHeader(_formatDate(date)),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, iIndex) {
                final item = items[iIndex];
                if (item is ScanResultModel) {
                  return _buildScanCard(item);
                } else if (item is HealthRecordModel) {
                  return _buildHealthRecordCard(item);
                }
                return const SizedBox();
              },
            ),
            if (index == dates.length - 1) const SizedBox(height: 20),
          ],
        );
      },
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
    final Color cardBg = isDroop
        ? const Color(0xFFFFF0E6)
        : const Color(0xFFE8F5E9);
    final Color statusBg = isDroop
        ? const Color(0xFFFF9800)
        : const Color(0xFF4CAF50);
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
                  style: TextStyle(fontSize: 14, color: Color(0xFF9E9E9E)),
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

  // ===== HEALTH RECORD CARD =====
  Widget _buildHealthRecordCard(HealthRecordModel record) {
    Color cardColor;
    IconData icon;

    // Mapping warna berdasarkan tipe
    switch (record.type) {
      case 'Oxygen Saturation':
        cardColor = const Color(0xFFE3F2FD);
        icon = Icons.opacity_rounded;
        break;
      case 'Heart Rate':
        cardColor = const Color(0xFFFFEBEE);
        icon = Icons.favorite_rounded;
        break;
      case 'Blood Pressure':
        cardColor = const Color(0xFFF3E5F5);
        icon = Icons.speed_rounded;
        break;
      case 'Handgrip Left':
      case 'Handgrip Right':
        cardColor = const Color(0xFFFFF3E0);
        icon = Icons.fitness_center_rounded;
        break;
      default:
        cardColor = Colors.white;
        icon = Icons.health_and_safety_rounded;
    }

    final Color statusColor = record.status == 'Normal'
        ? const Color(0xFF4CAF50)
        : (record.status == 'Warning'
              ? const Color(0xFFFF9800)
              : const Color(0xFFEF5350));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D2D2D),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 14, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      record.type,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                _formatTime(record.recordDate),
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.black.withOpacity(0.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                record.value,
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
                  record.unit,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF9E9E9E),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  record.status,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            record.description,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF5A5A5A),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }
}
