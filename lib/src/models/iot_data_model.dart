/// Model data untuk response dari ESP32 Health Monitor IoT
class SensorData {
  final double? spo2;
  final double? heartRate;
  final double? bpSystolic;
  final double? bpDiastolic;
  final double? gripLeft;
  final double? gripRight;
  final int? battery;
  final DateTime? lastHeartScan;
  final DateTime? lastBloodPressureScan;
  final DateTime? lastOxygenScan;
  final DateTime? lastGripLeftScan;
  final DateTime? lastGripRightScan;
  final DateTime timestamp;

  SensorData({
    this.spo2,
    this.heartRate,
    this.bpSystolic,
    this.bpDiastolic,
    this.gripLeft,
    this.gripRight,
    this.battery,
    this.lastHeartScan,
    this.lastBloodPressureScan,
    this.lastOxygenScan,
    this.lastGripLeftScan,
    this.lastGripRightScan,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Parse dari JSON response ESP32 endpoint GET /data
  /// Format: {"bp":{"sys":120,"dia":80},"spo2":95.5,"hr":98,"grip":35.2,"bat":85}
  factory SensorData.fromJson(Map<String, dynamic> json) {
    double? bpSys;
    double? bpDia;

    if (json['bp'] != null && json['bp'] is Map) {
      bpSys = (json['bp']['sys'] as num?)?.toDouble();
      bpDia = (json['bp']['dia'] as num?)?.toDouble();
    }

    return SensorData(
      spo2: (json['spo2'] as num?)?.toDouble(),
      heartRate: (json['hr'] as num?)?.toDouble(),
      bpSystolic: bpSys,
      bpDiastolic: bpDia,
      gripLeft: (json['grip_l'] as num?)?.toDouble(),
      gripRight: (json['grip_r'] as num?)?.toDouble(),
      battery: (json['bat'] as num?)?.toInt(),
    );
  }

  SensorData copyWith({
    double? spo2,
    double? heartRate,
    double? bpSystolic,
    double? bpDiastolic,
    double? gripLeft,
    double? gripRight,
    int? battery,
    DateTime? lastHeartScan,
    DateTime? lastBloodPressureScan,
    DateTime? lastOxygenScan,
    DateTime? lastGripLeftScan,
    DateTime? lastGripRightScan,
  }) {
    return SensorData(
      spo2: spo2 ?? this.spo2,
      heartRate: heartRate ?? this.heartRate,
      bpSystolic: bpSystolic ?? this.bpSystolic,
      bpDiastolic: bpDiastolic ?? this.bpDiastolic,
      gripLeft: gripLeft ?? this.gripLeft,
      gripRight: gripRight ?? this.gripRight,
      battery: battery ?? this.battery,
      lastHeartScan: lastHeartScan ?? this.lastHeartScan,
      lastBloodPressureScan: lastBloodPressureScan ?? this.lastBloodPressureScan,
      lastOxygenScan: lastOxygenScan ?? this.lastOxygenScan,
      lastGripLeftScan: lastGripLeftScan ?? this.lastGripLeftScan,
      lastGripRightScan: lastGripRightScan ?? this.lastGripRightScan,
      timestamp: DateTime.now(),
    );
  }

  /// Data kosong (belum ada pengukuran)
  factory SensorData.empty() => SensorData();

  bool get hasSpo2 => spo2 != null && spo2! > 0;
  bool get hasHeartRate => heartRate != null && heartRate! > 0;
  bool get hasBloodPressure =>
      bpSystolic != null && bpSystolic! > 0 && bpDiastolic != null && bpDiastolic! > 0;
  bool get hasGrip => (gripLeft != null && gripLeft! > 0) || (gripRight != null && gripRight! > 0);
  bool get hasGripLeft => gripLeft != null && gripLeft! > 0;
  bool get hasGripRight => gripRight != null && gripRight! > 0;
  bool get hasAnyData => hasSpo2 || hasHeartRate || hasBloodPressure || hasGrip;

  /// Status kesehatan berdasarkan nilai sensor
  String get spo2Status {
    if (!hasSpo2) return 'N/A';
    if (spo2! >= 95) return 'Normal';
    if (spo2! >= 90) return 'Warning';
    return 'Danger';
  }

  String get heartRateStatus {
    if (!hasHeartRate) return 'N/A';
    if (heartRate! >= 60 && heartRate! <= 100) return 'Normal';
    if (heartRate! >= 50 && heartRate! <= 110) return 'Warning';
    return 'Danger';
  }

  String get bpStatus {
    if (!hasBloodPressure) return 'N/A';
    if (bpSystolic! < 120 && bpDiastolic! < 80) return 'Normal';
    if ((bpSystolic! >= 120 && bpSystolic! < 140) ||
        (bpDiastolic! >= 80 && bpDiastolic! < 90)) return 'Warning';
    return 'Danger';
  }

  String get gripStatus {
    if (!hasGrip) return 'N/A';
    final val = (gripLeft ?? 0) > (gripRight ?? 0) ? gripLeft! : (gripRight ?? 0);
    if (val >= 40) return 'Normal';
    if (val >= 30) return 'Warning';
    return 'Danger';
  }

  String get gripLeftStatus {
    if (!hasGripLeft) return 'N/A';
    if (gripLeft! >= 40) return 'Normal';
    if (gripLeft! >= 30) return 'Warning';
    return 'Danger';
  }

  String get gripRightStatus {
    if (!hasGripRight) return 'N/A';
    if (gripRight! >= 40) return 'Normal';
    if (gripRight! >= 30) return 'Warning';
    return 'Danger';
  }
}

/// Status perangkat ESP32
class DeviceStatus {
  final bool isConnected;
  final bool max30102Ok;
  final bool hx711Ok;
  final bool ads1115Ok;
  final int battery;

  DeviceStatus({
    this.isConnected = false,
    this.max30102Ok = false,
    this.hx711Ok = false,
    this.ads1115Ok = false,
    this.battery = 0,
  });

  /// Parse dari JSON response ESP32 endpoint GET /status
  /// Format: {"sta":1,"max":1,"hx":1,"ads":1,"bat":85}
  factory DeviceStatus.fromJson(Map<String, dynamic> json) {
    return DeviceStatus(
      isConnected: true,
      max30102Ok: json['max'] == 1 || json['max'] == true,
      hx711Ok: json['hx'] == 1 || json['hx'] == true,
      ads1115Ok: json['ads'] == 1 || json['ads'] == true,
      battery: (json['bat'] as num?)?.toInt() ?? 0,
    );
  }

  factory DeviceStatus.disconnected() => DeviceStatus();

  bool get allSensorsOk => max30102Ok && hx711Ok && ads1115Ok;
}
