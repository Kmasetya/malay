import 'package:flutter/material.dart';
import 'package:lomba/src/core/medicine_schedule_service.dart';
import 'package:lomba/src/core/notification_service.dart';
import 'package:lomba/src/core/tutorial_overlay.dart';
import 'package:lomba/src/pages/obat/atur_jam.dart';

class JadwalAlarmPage extends StatefulWidget {
  final String title;
  final String label; // e.g. "3 Kali Sehari"
  final String type;  // "obat" or "minum"
  final int frekuensi;

  const JadwalAlarmPage({
    super.key,
    required this.title,
    required this.label,
    required this.type,
    required this.frekuensi,
  });

  @override
  State<JadwalAlarmPage> createState() => _JadwalAlarmPageState();
}

class _JadwalAlarmPageState extends State<JadwalAlarmPage> {
  List<MedicineSchedule> _schedules = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSchedules();

    // Tampilkan tutorial pop-up (hanya muncul pertama kali)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final isMinumType = widget.type == 'minum';
        final int intervalJam = widget.frekuensi > 1 ? (24 ~/ widget.frekuensi) : 24;
        final String intervalDesc = widget.frekuensi > 1
            ? 'Pop-up pengingat akan muncul setiap $intervalJam jam sekali (${widget.frekuensi} kali sehari).'
            : 'Pop-up pengingat akan muncul 1 kali sehari.';
        TutorialOverlay.showPageTutorial(
          context: context,
          pageKey: 'jadwal_alarm',
          title: 'Daftar Alarm - ${widget.label}',
          description:
              'Anda memilih ${widget.label} untuk ${isMinumType ? "Minum" : "Obat"}.\n\n'
              'Silakan "Bikin Alarm Baru" untuk menentukan jam awalnya. '
              'Nanti jumlah alarm akan dibuat sesuai pilihan frekuensi Anda!\n\n'
              '$intervalDesc',
          icon: isMinumType ? Icons.water_drop_rounded : Icons.medication_rounded,
          iconColor: isMinumType ? const Color(0xFF29B6F6) : const Color(0xFF42A5F5),
        );
      }
    });
  }

  Future<void> _loadSchedules() async {
    final allSchedules = await MedicineScheduleService.getSchedules();

    // Filter jadwal berdasarkan type dan label yang sesuai
    final filtered = allSchedules.where((s) {
      return s.type == widget.type && s.label.contains(widget.label);
    }).toList();

    // Sort berdasarkan waktu
    filtered.sort((a, b) => _timeToMinutes(a.time).compareTo(_timeToMinutes(b.time)));

    setState(() {
      _schedules = filtered;
      _isLoading = false;
    });
  }

  int _timeToMinutes(String timeStr) {
    if (timeStr.isEmpty) return 0;
    final parts = timeStr.trim().split(' ');
    if (parts.length != 2) return 0;
    final timeParts = parts[0].split(':');
    if (timeParts.length != 2) return 0;

    int h = int.tryParse(timeParts[0]) ?? 0;
    final int m = int.tryParse(timeParts[1]) ?? 0;

    if (parts[1].toUpperCase() == 'PM' && h != 12) h += 12;
    if (parts[1].toUpperCase() == 'AM' && h == 12) h = 0;

    return h * 60 + m;
  }

  /// Navigasi ke AturJamPage untuk membuat jadwal baru
  Future<void> _createNewSchedules() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AturJamPage(
          title: 'Jam Obat - ${widget.label}',
          label: widget.label,
          type: widget.type,
          frekuensi: widget.frekuensi,
        ),
      ),
    );
    if (result != null) {
      _loadSchedules();
    }
  }

  /// Navigasi ke AturJamPage untuk mengedit jadwal yang ada
  /// Saat mengubah satu jam, semua jam lainnya ikut berubah berdasarkan interval
  Future<void> _editSchedule(MedicineSchedule schedule) async {
    // Kumpulkan semua ID jadwal dalam grup ini (urut berdasarkan waktu)
    final allIds = _schedules.map((s) => s.id).toList();

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AturJamPage(
          title: 'Ubah Jam - ${widget.label}',
          label: widget.label,
          type: widget.type,
          frekuensi: widget.frekuensi,
          editingScheduleId: schedule.id,
          siblingScheduleIds: allIds,
          initialTime: schedule.time,
        ),
      ),
    );
    if (result != null) {
      _loadSchedules();
    }
  }

  /// Hapus semua jadwal terkait dan buat ulang
  Future<void> _deleteAllSchedules() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Jadwal'),
        content: const Text('Apakah Anda yakin ingin menghapus semua jadwal ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      for (final s in _schedules) {
        await MedicineScheduleService.removeSchedule(s.id);
        await NotificationService.cancelForMedicine(s.id);
      }
      _loadSchedules();
    }
  }

  @override
  Widget build(BuildContext context) {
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
          'Alarm',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Label frekuensi + info interval
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFE0E0E0), width: 1),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.frekuensi} x sehari',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.frekuensi > 1
                            ? 'Pop-up pengingat muncul setiap ${24 ~/ widget.frekuensi} jam sekali'
                            : 'Pop-up pengingat muncul 1 kali sehari',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF9E9E9E),
                        ),
                      ),
                    ],
                  ),
                ),

                // Daftar alarm atau pesan kosong
                Expanded(
                  child: _schedules.isEmpty
                      ? _buildEmptyState()
                      : ListView.separated(
                          padding: EdgeInsets.zero,
                          itemCount: _schedules.length,
                          separatorBuilder: (_, __) => const Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFE0E0E0),
                            indent: 20,
                            endIndent: 20,
                          ),
                          itemBuilder: (context, index) {
                            return _buildAlarmCard(_schedules[index]);
                          },
                        ),
                ),

                // Tombol bawah
                if (_schedules.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _createNewSchedules,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2D2D2D),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(32),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Buat Jadwal Baru',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: OutlinedButton(
                              onPressed: _deleteAllSchedules,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: const BorderSide(color: Colors.red),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(32),
                                ),
                              ),
                              child: const Text(
                                'Hapus Semua',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed: () async {
                                // Hapus jadwal lama, lalu buat ulang
                                for (final s in _schedules) {
                                  await MedicineScheduleService.removeSchedule(s.id);
                                }
                                _createNewSchedules();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2D2D2D),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(32),
                                ),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Atur Ulang',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.alarm_off_rounded,
            size: 64,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 16),
          Text(
            'Belum ada jadwal',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tekan tombol di bawah untuk\nmembuat jadwal baru',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlarmCard(MedicineSchedule schedule) {
    // Parse time string ke komponen
    final parts = schedule.time.trim().split(' ');
    final timePart = parts[0]; // e.g. "7:00"
    final period = parts.length > 1 ? parts[1] : ''; // "AM" or "PM"

    final timeParts = timePart.split(':');
    final hour = timeParts[0];
    final minute = timeParts.length > 1 ? timeParts[1] : '00';

    return InkWell(
      onTap: () => _editSchedule(schedule),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            // Waktu besar
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$hour:$minute',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.w300,
                          color: Color(0xFF1A1A1A),
                          height: 1.0,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          period,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Alarm',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            ),
            // Chevron untuk edit
            const Icon(
              Icons.chevron_right,
              color: Color(0xFF9E9E9E),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
