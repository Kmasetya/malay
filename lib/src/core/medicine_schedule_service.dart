import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class MedicineSchedule {
  final String id;
  final String label;       // e.g. "1 Kali Sehari"
  final String time;        // e.g. "7:00 AM"
  final String type;        // "obat" or "minum"
  final String createdAt;
  bool isTaken;

  MedicineSchedule({
    required this.id,
    required this.label,
    required this.time,
    required this.type,
    required this.createdAt,
    this.isTaken = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'label': label,
        'time': time,
        'type': type,
        'createdAt': createdAt,
        'isTaken': isTaken,
      };

  factory MedicineSchedule.fromMap(Map<String, dynamic> map) =>
      MedicineSchedule(
        id: map['id'] ?? '',
        label: map['label'] ?? '',
        time: map['time'] ?? '',
        type: map['type'] ?? 'obat',
        createdAt: map['createdAt'] ?? '',
        isTaken: map['isTaken'] ?? false,
      );
}

class MedicineScheduleService {
  static const String _key = 'medicine_schedules';

  /// Get all saved schedules
  static Future<List<MedicineSchedule>> getSchedules() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_key);
    if (jsonStr == null || jsonStr.isEmpty) return [];

    final List<dynamic> list = jsonDecode(jsonStr);
    return list.map((e) => MedicineSchedule.fromMap(e)).toList();
  }

  /// Save a new schedule
  static Future<void> addSchedule(MedicineSchedule schedule) async {
    final schedules = await getSchedules();
    schedules.add(schedule);
    await _saveAll(schedules);
  }

  /// Remove a schedule by id
  static Future<void> removeSchedule(String id) async {
    final schedules = await getSchedules();
    schedules.removeWhere((s) => s.id == id);
    await _saveAll(schedules);
  }

  /// Mark a schedule as taken / not taken
  static Future<void> toggleTaken(String id) async {
    final schedules = await getSchedules();
    for (final s in schedules) {
      if (s.id == id) {
        s.isTaken = !s.isTaken;
        break;
      }
    }
    await _saveAll(schedules);
  }

  /// Update the time of a specific schedule by id
  static Future<void> updateScheduleTime(String id, String newTime) async {
    final schedules = await getSchedules();
    for (int i = 0; i < schedules.length; i++) {
      if (schedules[i].id == id) {
        schedules[i] = MedicineSchedule(
          id: schedules[i].id,
          label: schedules[i].label,
          time: newTime,
          type: schedules[i].type,
          createdAt: schedules[i].createdAt,
          isTaken: schedules[i].isTaken,
        );
        break;
      }
    }
    await _saveAll(schedules);
  }

  /// Reset all isTaken flags (called at the start of a new day)
  static Future<void> resetAllTaken() async {
    final schedules = await getSchedules();
    for (final s in schedules) {
      s.isTaken = false;
    }
    await _saveAll(schedules);
  }

  static Future<void> _saveAll(List<MedicineSchedule> schedules) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(schedules.map((e) => e.toMap()).toList());
    await prefs.setString(_key, jsonStr);
  }
}
