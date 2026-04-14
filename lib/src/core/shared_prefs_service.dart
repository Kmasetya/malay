import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsService {
  static const String _keyFullName = 'profile_full_name';
  static const String _keyEmail = 'profile_email';
  static const String _keyPhone = 'profile_phone';
  static const String _keyAddress = 'profile_address';
  static const String _keyCountry = 'profile_country';
  static const String _keyGenre = 'profile_genre';
  static const String _keyProfileImage = 'profile_image';

  // Menyimpan semua data profil sekaligus
  static Future<void> saveProfile({
    required String fullName,
    required String email,
    required String phone,
    required String address,
    required String country,
    required String genre,
    String? profileImage,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFullName, fullName);
    await prefs.setString(_keyEmail, email);
    await prefs.setString(_keyPhone, phone);
    await prefs.setString(_keyAddress, address);
    await prefs.setString(_keyCountry, country);
    await prefs.setString(_keyGenre, genre);
    if (profileImage != null) {
      await prefs.setString(_keyProfileImage, profileImage);
    }
  }

  // Mengambil semua data profil (mengembalikan Map)
  static Future<Map<String, String>> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'fullName': prefs.getString(_keyFullName) ?? 'Kama',
      'email': prefs.getString(_keyEmail) ?? 'kama@gmail.com',
      'phone': prefs.getString(_keyPhone) ?? '123-456-7890',
      'address': prefs.getString(_keyAddress) ?? '45 New Avenue, New York',
      'country': prefs.getString(_keyCountry) ?? 'United States',
      'genre': prefs.getString(_keyGenre) ?? 'Female',
      'profileImage': prefs.getString(_keyProfileImage) ?? '',
    };
  }
}
