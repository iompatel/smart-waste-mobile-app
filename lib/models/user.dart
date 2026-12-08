/// Account model matching SmartWasteWebPortal citizen, worker, and admin records.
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
    this.firebaseProvider,
    this.disabled = false,
    this.lastLoginAt,
    this.workerOnline = false,
    this.workerLastSeenAt,
    this.workerSkills = const [],
    this.ratingAverage = 0,
    this.ratingCount = 0,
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
  final String? firebaseProvider;
  final bool disabled;
  final String? lastLoginAt;
  final bool workerOnline;
  final String? workerLastSeenAt;
  final List<String> workerSkills;
  final double ratingAverage;
  final int ratingCount;

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    if (combined.isNotEmpty) return combined;
    return role == 'worker' ? 'Worker #$id' : 'User #$id';
  }

  String get initials {
    final f = firstName.trim().isNotEmpty ? firstName.trim()[0] : '';
    final l = lastName.trim().isNotEmpty ? lastName.trim()[0] : '';
    final joined = '$f$l'.toUpperCase();
    return joined.isEmpty ? 'SW' : joined;
  }

  bool get isWorkerOnlineRecent {
    if (!workerOnline) return false;
    final seen = DateTime.tryParse(workerLastSeenAt ?? '');
    if (seen == null) return workerOnline;
    return DateTime.now().toUtc().difference(seen.toUtc()).inSeconds <= 120;
  }

  User copyWith({
    String? firstName,
    String? lastName,
    String? gender,
    String? mobile,
    String? email,
    String? role,
    String? address,
    String? profileImage,
    bool? workerOnline,
    String? workerLastSeenAt,
    List<String>? workerSkills,
    double? ratingAverage,
    int? ratingCount,
  }) {
    return User(
      id: id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      gender: gender ?? this.gender,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      role: role ?? this.role,
      address: address ?? this.address,
      profileImage: profileImage ?? this.profileImage,
      createdAt: createdAt,
      updatedAt: updatedAt,
      firebaseProvider: firebaseProvider,
      disabled: disabled,
      lastLoginAt: lastLoginAt,
      workerOnline: workerOnline ?? this.workerOnline,
      workerLastSeenAt: workerLastSeenAt ?? this.workerLastSeenAt,
      workerSkills: workerSkills ?? this.workerSkills,
      ratingAverage: ratingAverage ?? this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
    );
  }

  factory User.fromJson(Map<String, dynamic> json) {
    final skillsRaw = json['workerSkills'];
    return User(
      id: (json['id'] as num?)?.toInt() ?? 0,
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
      firebaseProvider: json['firebaseProvider'] as String?,
      disabled: (json['disabled'] as bool?) ?? false,
      lastLoginAt: json['lastLoginAt'] as String?,
      workerOnline: (json['workerOnline'] as bool?) ?? false,
      workerLastSeenAt: json['workerLastSeenAt'] as String?,
      workerSkills: skillsRaw is List
          ? skillsRaw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : const [],
      ratingAverage: (json['ratingAverage'] as num?)?.toDouble() ?? 0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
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
      'firebaseProvider': firebaseProvider,
      'disabled': disabled,
      'lastLoginAt': lastLoginAt,
      'workerOnline': workerOnline,
      'workerLastSeenAt': workerLastSeenAt,
      'workerSkills': workerSkills,
      'ratingAverage': ratingAverage,
      'ratingCount': ratingCount,
    };
  }
}
