import 'package:flutter/material.dart';

class AturJamPage extends StatefulWidget {
  final String title;
  const AturJamPage({super.key, this.title = 'Jam Obat Pertama'});

  @override
  State<AturJamPage> createState() => _AturJamPageState();
}

class _AturJamPageState extends State<AturJamPage> {
  // Default: jam 7, menit 00, AM
  int _selectedHour = 7;
  int _selectedMinute = 0;
  bool _isAm = true;

  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;
  late final FixedExtentScrollController _amPmController;

  static const double _itemExtent = 48.0;
  static const int _visibleItems = 7;

  @override
  void initState() {
    super.initState();
    // Hours 1–12
    _hourController = FixedExtentScrollController(
      initialItem: _selectedHour - 1,
    );
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );
    _amPmController = FixedExtentScrollController(initialItem: _isAm ? 0 : 1);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    _amPmController.dispose();
    super.dispose();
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
                onPressed: () {
                  final String hour = _selectedHour.toString();
                  final String minute = _selectedMinute.toString().padLeft(
                    2,
                    '0',
                  );
                  final String period = _isAm ? 'AM' : 'PM';
                  debugPrint('Jam tersimpan: $hour:$minute $period');
                  Navigator.pop(context, '$hour:$minute $period');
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
