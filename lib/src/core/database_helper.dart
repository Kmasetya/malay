import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:lomba/src/models/profile_model.dart';
import 'package:lomba/src/models/scan_result_model.dart';
import 'package:lomba/src/models/health_record_model.dart';

class DatabaseHelper {
  // Singleton
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'lomba_app.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabel profiles
    await db.execute('''
      CREATE TABLE profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fullName TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL,
        address TEXT NOT NULL,
        country TEXT NOT NULL,
        genre TEXT NOT NULL,
        profileImage TEXT
      )
    ''');

    // Tabel scan_results
    await db.execute('''
      CREATE TABLE scan_results (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        imagePath TEXT,
        asimetryScore REAL NOT NULL,
        facialDroop INTEGER NOT NULL,
        mouthStatus TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    // Tabel health_records
    await db.execute('''
      CREATE TABLE health_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        value TEXT NOT NULL,
        unit TEXT NOT NULL,
        status TEXT NOT NULL,
        description TEXT NOT NULL,
        recordDate TEXT NOT NULL
      )
    ''');

    // Insert default profile
    await db.insert('profiles', ProfileModel.defaultProfile().toMap());
  }

  // ==================== PROFILE ====================

  /// Ambil profil (selalu return row pertama, atau default jika kosong)
  Future<ProfileModel> getProfile() async {
    final db = await database;
    final maps = await db.query('profiles', limit: 1);

    if (maps.isNotEmpty) {
      return ProfileModel.fromMap(maps.first);
    }
    // Jika belum ada, insert default lalu return
    final defaultProfile = ProfileModel.defaultProfile();
    await db.insert('profiles', defaultProfile.toMap());
    return defaultProfile;
  }

  /// Simpan / update profil
  Future<void> updateProfile(ProfileModel profile) async {
    final db = await database;
    final existing = await db.query('profiles', limit: 1);

    if (existing.isNotEmpty) {
      await db.update(
        'profiles',
        profile.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      await db.insert('profiles', profile.toMap());
    }
  }

  // ==================== SCAN RESULTS ====================

  /// Simpan hasil scan
  Future<int> insertScanResult(ScanResultModel result) async {
    final db = await database;
    return await db.insert('scan_results', result.toMap()..remove('id'));
  }

  /// Ambil semua scan results, terbaru di atas
  Future<List<ScanResultModel>> getScanResults() async {
    final db = await database;
    final maps = await db.query(
      'scan_results',
      orderBy: 'createdAt DESC',
    );
    return maps.map((m) => ScanResultModel.fromMap(m)).toList();
  }

  // ==================== HEALTH RECORDS ====================

  /// Simpan health record
  Future<int> insertHealthRecord(HealthRecordModel record) async {
    final db = await database;
    return await db.insert('health_records', record.toMap()..remove('id'));
  }

  /// Ambil semua health records, terbaru di atas
  Future<List<HealthRecordModel>> getHealthRecords() async {
    final db = await database;
    final maps = await db.query(
      'health_records',
      orderBy: 'recordDate DESC',
    );
    return maps.map((m) => HealthRecordModel.fromMap(m)).toList();
  }

  /// Ambil health records berdasarkan tanggal
  Future<List<HealthRecordModel>> getHealthRecordsByDate(String date) async {
    final db = await database;
    final maps = await db.query(
      'health_records',
      where: 'recordDate = ?',
      whereArgs: [date],
      orderBy: 'id DESC',
    );
    return maps.map((m) => HealthRecordModel.fromMap(m)).toList();
  }
}
