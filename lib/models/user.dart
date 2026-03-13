class User {
  const User({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.mobile,
    required this.email,
    required this.role,
    required this.address,
    required this.profileImage,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String firstName;
  final String lastName;
  final String gender;
  final String mobile;
  final String email;
  final String role;
  final String address;
  final String? profileImage;
  final String createdAt;
  final String updatedAt;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] as num).toInt(),
      firstName: (json['firstName'] as String?) ?? '',
      lastName: (json['lastName'] as String?) ?? '',
      gender: (json['gender'] as String?) ?? '',
      mobile: (json['mobile'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'user',
      address: (json['address'] as String?) ?? '',
      profileImage: json['profileImage'] as String?,
      createdAt: (json['createdAt'] as String?) ?? '',
      updatedAt: (json['updatedAt'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'gender': gender,
      'mobile': mobile,
      'email': email,
      'role': role,
      'address': address,
      'profileImage': profileImage,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}

