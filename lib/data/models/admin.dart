import 'package:flutter/foundation.dart';

/// Admin specialization of User.
@immutable
class Admin {
  const Admin({
    required this.adminId,
    required this.userId,
    required this.contactNo,
    required this.registerDate,
  });

  final String adminId;
  final String userId;
  final String contactNo;
  final DateTime registerDate;

  Admin copyWith({
    String? adminId,
    String? userId,
    String? contactNo,
    DateTime? registerDate,
  }) {
    return Admin(
      adminId: adminId ?? this.adminId,
      userId: userId ?? this.userId,
      contactNo: contactNo ?? this.contactNo,
      registerDate: registerDate ?? this.registerDate,
    );
  }

  Map<String, dynamic> toJson() => {
        'admin_id': adminId,
        'user_id': userId,
        'contact_no': contactNo,
        'register_date': registerDate.toIso8601String(),
      };

  factory Admin.fromJson(Map<String, dynamic> json) => Admin(
        adminId: json['admin_id'] as String,
        userId: json['user_id'] as String,
        contactNo: json['contact_no'] as String,
        registerDate: DateTime.parse(json['register_date'] as String),
      );
}
