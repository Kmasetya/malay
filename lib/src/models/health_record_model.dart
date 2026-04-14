class HealthRecordModel {
  final int? id;
  final String type; // 'Oxygen Saturation', 'Heart Rate', 'Blood Pressure'
  final String value;
  final String unit;
  final String status;
  final String description;
  final String recordDate; // format: 'yyyy-MM-dd'

  HealthRecordModel({
    this.id,
    required this.type,
    required this.value,
    required this.unit,
    required this.status,
    required this.description,
    required this.recordDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'value': value,
      'unit': unit,
      'status': status,
      'description': description,
      'recordDate': recordDate,
    };
  }

  factory HealthRecordModel.fromMap(Map<String, dynamic> map) {
    return HealthRecordModel(
      id: map['id'] as int?,
      type: map['type'] as String? ?? '',
      value: map['value'] as String? ?? '',
      unit: map['unit'] as String? ?? '',
      status: map['status'] as String? ?? '',
      description: map['description'] as String? ?? '',
      recordDate: map['recordDate'] as String? ?? '',
    );
  }
}
