import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lomba/src/models/health_record_model.dart';
import 'package:lomba/src/models/profile_model.dart';

class SupabaseService {
  // Singleton
  SupabaseService._internal();
  static final SupabaseService instance = SupabaseService._internal();

  final _supabase = Supabase.instance.client;

  /// Simpan Health Record ke tabel "Health Records"
  Future<void> insertHealthRecord(HealthRecordModel record) async {
    try {
      final data = record.toMap();
      // Konversi SQLite camelCase → Supabase snake_case
      final supabaseData = {
        'type': data['type'],
        'value': data['value'],
        'unit': data['unit'],
        'status': data['status'],
        'description': data['description'],
        'record_date': data['recordDate'],
      };
      await _supabase
          .from('Health Records')
          .insert(supabaseData);
    } catch (e) {
      print('Error inserting health record to Supabase: $e');
    }
  }

  /// Ambil semua health records dari Supabase
  Future<List<HealthRecordModel>> getHealthRecords() async {
    try {
      final response = await _supabase
          .from('Health Records')
          .select()
          .order('record_date', ascending: false);

      return (response as List)
          .map((m) => HealthRecordModel.fromMap(m))
          .toList();
    } catch (e) {
      print('Error fetching health records from Supabase: $e');
      return [];
    }
  }

  // ==================== PROFILE ====================

  /// Simpan atau Update Profil ke tabel "Profiles"
  Future<void> updateProfile(ProfileModel profile) async {
    try {
      final data = profile.toMap();
      // Supabase uses snake_case, mapping here if needed
      final supabaseData = {
        'full_name': data['fullName'],
        'email': data['email'],
        'phone': data['phone'],
        'address': data['address'],
        'country': data['country'],
        'genre': data['genre'],
        'profile_image': data['profileImage'],
      };

      await _supabase
          .from('Profiles')
          .upsert(
            supabaseData,
            onConflict: 'email',
          ); // Upsert berdasarkan email
    } catch (e) {
      print('Error updating profile in Supabase: $e');
    }
  }

  /// Ambil profil dari Supabase
  Future<ProfileModel?> getProfile(String email) async {
    try {
      final response = await _supabase
          .from('Profiles')
          .select()
          .eq('email', email)
          .single();

      // Map back to camelCase for the model
      final map = {
        'id': response['id'],
        'fullName': response['full_name'],
        'email': response['email'],
        'phone': response['phone'],
        'address': response['address'],
        'country': response['country'],
        'genre': response['genre'],
        'profileImage': response['profile_image'],
      };

      return ProfileModel.fromMap(map);
    } catch (e) {
      print('Error fetching profile from Supabase: $e');
      return null;
    }
  }

  /// Sync data dari SQLite ke Supabase (opsional)
  Future<void> syncFromLocal(List<HealthRecordModel> localRecords) async {
    for (var record in localRecords) {
      await insertHealthRecord(record);
    }
  }
}
