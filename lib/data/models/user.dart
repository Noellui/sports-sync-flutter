import 'package:flutter/foundation.dart';

/// Role stored in the single `Users` table (ISA Admin / Player).
enum UserRole {
  player('player'),
  admin('admin');

  const UserRole(this.value);

  final String value;

  static UserRole fromJson(String v) =>
      UserRole.values.firstWhere((e) => e.value == v, orElse: () => player);
}

/// Account status.
enum UserStatus {
  active('active'),
  suspended('suspended');

  const UserStatus(this.value);

  final String value;

  static UserStatus fromJson(String v) =>
      UserStatus.values.firstWhere((e) => e.value == v, orElse: () => active);
}

/// Base user — either a player or an admin.
@immutable
class User {
  const User({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.passwordHash,
    required this.role,
    required this.registrationDate,
    this.accountStatus = UserStatus.active,
    this.profileImage,
  });

  final String userId;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String passwordHash;
  final UserRole role;
  final DateTime registrationDate;
  final UserStatus accountStatus;
  final String? profileImage;

  User copyWith({
    String? userId,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? passwordHash,
    UserRole? role,
    DateTime? registrationDate,
    UserStatus? accountStatus,
    String? profileImage,
  }) {
    return User(
      userId: userId ?? this.userId,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      passwordHash: passwordHash ?? this.passwordHash,
      role: role ?? this.role,
      registrationDate: registrationDate ?? this.registrationDate,
      accountStatus: accountStatus ?? this.accountStatus,
      profileImage: profileImage ?? this.profileImage,
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'full_name': fullName,
    'email': email,
    'phone_number': phoneNumber,
    'password_hash': passwordHash,
    'role': role.value,
    'registration_date': registrationDate.toIso8601String(),
    'account_status': accountStatus.value,
    'profile_image': profileImage,
  };

  factory User.fromJson(Map<String, dynamic> json) => User(
    userId: json['user_id'] as String,
    fullName: json['full_name'] as String,
    email: json['email'] as String,
    phoneNumber: json['phone_number'] as String? ?? '',
    passwordHash: json['password_hash'] as String,
    role: UserRole.fromJson(json['role'] as String),
    registrationDate: DateTime.parse(json['registration_date'] as String),
    accountStatus: UserStatus.fromJson(
      json['account_status'] as String? ?? 'active',
    ),
    profileImage: json['profile_image'] as String?,
  );

  @override
  String toString() => 'User($userId, $fullName, ${role.value})';
}
