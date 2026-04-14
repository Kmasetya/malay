class ProfileModel {
  final int? id;
  final String fullName;
  final String email;
  final String phone;
  final String address;
  final String country;
  final String genre;
  final String? profileImage;

  ProfileModel({
    this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.address,
    required this.country,
    required this.genre,
    this.profileImage,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'address': address,
      'country': country,
      'genre': genre,
      'profileImage': profileImage,
    };
  }

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'] as int?,
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      address: map['address'] as String? ?? '',
      country: map['country'] as String? ?? 'United States',
      genre: map['genre'] as String? ?? 'Female',
      profileImage: map['profileImage'] as String?,
    );
  }

  /// Default profile for first-time users
  factory ProfileModel.defaultProfile() {
    return ProfileModel(
      id: 1,
      fullName: 'Kama',
      email: 'kama@gmail.com',
      phone: '123-456-7890',
      address: '45 New Avenue, New York',
      country: 'United States',
      genre: 'Female',
    );
  }
}
