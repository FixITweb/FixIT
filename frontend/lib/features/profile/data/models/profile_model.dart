class ProfileModel {
  final int id;
  final String username;
  final String role;
  final DateTime createdAt;
  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;

  ProfileModel({
    required this.id,
    required this.username,
    required this.role,
    required this.createdAt,
    this.firstName = '',
    this.lastName = '',
    this.email = '',
    this.phoneNumber = '',
  });

  /// "Hana Tesfaye" when a real name is set, otherwise the username.
  String get displayName {
    final full = '$firstName $lastName'.trim();
    return full.isEmpty ? username : full;
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'],
      username: json['username'],
      role: json['role'],
      createdAt: DateTime.parse(json['created_at']),
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'role': role,
      'created_at': createdAt.toIso8601String(),
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'phone_number': phoneNumber,
    };
  }
}
