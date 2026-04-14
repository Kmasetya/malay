import 'package:flutter/material.dart';
import 'package:lomba/src/core/medicine_schedule_service.dart';
import 'package:lomba/src/core/notification_service.dart';
import 'package:lomba/src/core/tutorial_overlay.dart';

class AturJamPage extends StatefulWidget {
  final String title;
  final String label;  // e.g. "1 Kali Sehari"
  final String type;   // "obat" or "minum"
  final int frekuensi; // 1, 2, or 3
  final String? editingScheduleId; // ID jadwal yang sedang diedit (null = buat baru)
  final List<String>? siblingScheduleIds; // Semua ID jadwal dalam grup (untuk update semua)
  final String? initialTime;       // Waktu awal untuk mode edit, e.g. "7:00 AM"

  const AturJamPage({
    super.key,
    this.title = 'Jam Obat Pertama',
    this.label = '',
    this.type = 'obat',
    this.frekuensi = 1,
    this.editingScheduleId,
    this.siblingScheduleIds,
    this.initialTime,
  });

  @override
  State<AturJamPage> createState() => _AturJamPageState();
}

class _AturJamPageState extends State<AturJamPage> {
  // Default: jam 7, menit 00, AM
  int _selectedHour = 7;
  int _selectedMinute = 0;
  bool _isAm = true;

  bool get _isEditing => widget.editingScheduleId != null;

  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _amPmController;

  static const double _itemExtent = 48.0;
  static const int _visibleItems = 7;

  @override
  void initState() {
    super.initState();

    // Parse initialTime jika mode edit
    if (widget.initialTime != null && widget.initialTime!.isNotEmpty) {
      _parseInitialTime(widget.initialTime!);
    } else {
      // Default to current time for new alarm
      final now = DateTime.now();
      _selectedHour = now.hour;
      if (_selectedHour == 0) {
        _selectedHour = 12;
        _isAm = true;
      } else if (_selectedHour == 12) {
        _isAm = false;
      } else if (_selectedHour > 12) {
        _selectedHour -= 12;
        _isAm = false;
      } else {
        _isAm = true;
      }
      _selectedMinute = now.minute;
    }

    // Hours 1–12
    _hourController = FixedExtentScrollController(
      initialItem: _selectedHour - 1,
    );
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );
    _amPmController = FixedExtentScrollController(initialItem: _isAm ? 0 : 1);

    // Tampilkan tutorial pop-up (hanya muncul pertama kali)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final actionText = _isEditing ? 'mengubah jadwal' : 'membuat jadwal baru';
        // Hitung interval jam: 24 / frekuensi
        final int intervalJam = widget.frekuensi > 1 ? (24 ~/ widget.frekuensi) : 24;
        final String intervalInfo = widget.frekuensi > 1
            ? '\n\nPop-up pengingat akan muncul setiap $intervalJam jam sekali '
              '(${widget.frekuensi} kali sehari).'
            : '\n\nPop-up pengingat akan muncul 1 kali sehari pada jam yang Anda tentukan.';
        TutorialOverlay.showPageTutorial(
          context: context,
          pageKey: 'atur_jam',
          title: 'Atur Jam Otomatis',
          description:
              'Saat Anda $actionText untuk pemakaian ${widget.frekuensi} Kali Sehari, '
              'sistem akan otomatis menghitung jeda waktu untuk dosis berikutnya '
              'agar Anda meminumnya tepat pada waktunya.$intervalInfo',
          icon: Icons.access_time_filled_rounded,
          iconColor: const Color(0xFF67B5C6),
        );
      }
    });
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _amPmController.dispose();
    super.dispose();
  }

  /// Parse string waktu "7:00 AM" ke _selectedHour, _selectedMinute, _isAm
  void _parseInitialTime(String timeStr) {
    final parts = timeStr.trim().split(' ');
    if (parts.length != 2) return;

    final timeParts = parts[0].split(':');
    if (timeParts.length != 2) return;

    final int h = int.tryParse(timeParts[0]) ?? 7;
    final int m = int.tryParse(timeParts[1]) ?? 0;
    final bool isAm = parts[1].toUpperCase() == 'AM';

    _selectedHour = h;
    _selectedMinute = m;
    _isAm = isAm;
  }

  Future<void> _saveSchedule() async {
    if (_isEditing) {
      // === MODE EDIT: update semua jadwal dalam grup ===
      // Hitung jam base dari input user (format 24 jam)
      final int baseHour24 = _isAm
          ? (_selectedHour == 12 ? 0 : _selectedHour)
          : (_selectedHour == 12 ? 12 : _selectedHour + 12);
      final int baseMinute = _selectedMinute;

      // Hitung interval: 24 / frekuensi
      final int intervalHours = widget.frekuensi > 1 ? (24 ~/ widget.frekuensi) : 0;

      final siblings = widget.siblingScheduleIds ?? [widget.editingScheduleId!];

      for (int i = 0; i < siblings.length; i++) {
        // Hitung waktu untuk setiap dosis
        final int totalMinutes = (baseHour24 * 60 + baseMinute) + (i * intervalHours * 60);
        int h = (totalMinutes ~/ 60) % 24;
        final int m = totalMinutes % 60;

        final String period = h >= 12 ? 'PM' : 'AM';
        if (h == 0) h = 12;
        else if (h > 12) h -= 12;

        final String timeStr = '${h.toString()}:${m.toString().padLeft(2, '0')} $period';

        await MedicineScheduleService.updateScheduleTime(siblings[i], timeStr);
        debugPrint('Jadwal ${i + 1} diupdate: $timeStr');
      }

      // Reschedule semua notifikasi setelah update
      await NotificationService.rescheduleAll();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Semua ${siblings.length} jadwal berhasil diubah.'),
            backgroundColor: const Color(0xFF2D2D2D),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        Navigator.pop(context, "Updated");
      }
      return;
    }

    // === MODE BARU: Buat jadwal baru ===
    final DateTime now = DateTime.now();
    DateTime baseTime = DateTime(
      now.year,
      now.month,
      now.day,
      _isAm ? (_selectedHour == 12 ? 0 : _selectedHour) : (_selectedHour == 12 ? 12 : _selectedHour + 12),
      _selectedMinute,
    );

    // Tentukan interval jam antar minum (24 jam / frekuensi)
    // 1x sehari = 0 jam interval, 2x sehari = setiap 12 jam, 3x sehari = setiap 8 jam
    final int intervalHours = widget.frekuensi > 1 ? (24 ~/ widget.frekuensi) : 0;

    for (int i = 0; i < widget.frekuensi; i++) {
      DateTime scheduleTime = baseTime.add(Duration(hours: i * intervalHours));
      
      int h = scheduleTime.hour;
      final int m = scheduleTime.minute;
      final String period = h >= 12 ? 'PM' : 'AM';
      if (h == 0) h = 12;
      else if (h > 12) h -= 12;

      final String timeStr = '${h.toString()}:${m.toString().padLeft(2, '0')} $period';
      final String timeLabel = widget.frekuensi > 1 ? '${widget.label} (Dosis ${i + 1})' : widget.label;

      final schedule = MedicineSchedule(
        id: '${DateTime.now().millisecondsSinceEpoch}_$i',
        label: timeLabel.isNotEmpty ? timeLabel : widget.title,
        time: timeStr,
        type: widget.type,
        createdAt: DateTime.now().toIso8601String(),
      );

      await MedicineScheduleService.addSchedule(schedule);
      // Jadwalkan notifikasi untuk setiap dosis
      await NotificationService.scheduleForMedicine(schedule);
      debugPrint('Jam tersimpan + notif dijadwalkan: $timeStr — $timeLabel');
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Jadwal ${widget.type} berhasil disimpan untuk ${widget.frekuensi} kali sehari.'),
          backgroundColor: const Color(0xFF2D2D2D),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      Navigator.pop(context, "Success");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F0F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0F0F0),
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
        centerTitle: false,
        title: Text(
          widget.title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A1A1A),
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32),

            // ===== TIME PICKER =====
            _buildTimePicker(),

            const SizedBox(height: 32),

            // ===== SAVE BUTTON =====
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _saveSchedule,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D2D2D),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(32),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimePicker() {
    return Container(
      height: _itemExtent * _visibleItems,
      decoration: BoxDecoration(
        color: const Color(0xFFE0E0E0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Highlight bar (selected row)
          Positioned(
            left: 0,
            right: 0,
            child: Container(
              height: _itemExtent,
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D2D),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),

          // Kolom jam, menit, AM/PM
          Row(
            children: [
              // Hours
              Expanded(
                flex: 2,
                child: _buildScrollColumn(
                  controller: _hourController,
                  itemCount: 12,
                  labelBuilder: (i) => (i + 1).toString(),
                  onChanged: (i) => setState(() => _selectedHour = i + 1),
                  selectedIndex: _selectedHour - 1,
                ),
              ),

              // Minutes
              Expanded(
                flex: 2,
                child: _buildScrollColumn(
                  controller: _minuteController,
                  itemCount: 60,
                  labelBuilder: (i) => i.toString().padLeft(2, '0'),
                  onChanged: (i) => setState(() => _selectedMinute = i),
                  selectedIndex: _selectedMinute,
                ),
              ),

              // AM / PM
              Expanded(
                flex: 2,
                child: _buildScrollColumn(
                  controller: _amPmController,
                  itemCount: 2,
                  labelBuilder: (i) => i == 0 ? 'AM' : 'PM',
                  onChanged: (i) => setState(() => _isAm = i == 0),
                  selectedIndex: _isAm ? 0 : 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScrollColumn({
    required FixedExtentScrollController controller,
    required int itemCount,
    required String Function(int) labelBuilder,
    required void Function(int) onChanged,
    required int selectedIndex,
  }) {
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: _itemExtent,
      physics: const FixedExtentScrollPhysics(),
      diameterRatio: 3.0,
      onSelectedItemChanged: onChanged,
      childDelegate: ListWheelChildBuilderDelegate(
        builder: (context, index) {
          final int wrappedIndex = index % itemCount;
          final bool isSelected = wrappedIndex == selectedIndex;
          return Center(
            child: Text(
              labelBuilder(wrappedIndex),
              style: TextStyle(
                fontSize: 20,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected ? Colors.white : const Color(0xFF5A5A5A),
              ),
            ),
          );
        },
        childCount: itemCount,
      ),
    );
  }
}
