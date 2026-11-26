import 'package:flutter/foundation.dart';

/// Role within a team.
enum MemberRole {
  captain('captain'),
  member('member');

  const MemberRole(this.value);

  final String value;

  static MemberRole fromJson(String v) => MemberRole.values
      .firstWhere((e) => e.value == v, orElse: () => member);
}

/// Membership lifecycle.
enum MembershipStatus {
  active('active'),
  left('left');

  const MembershipStatus(this.value);

  final String value;

  static MembershipStatus fromJson(String v) => MembershipStatus.values
      .firstWhere((e) => e.value == v, orElse: () => active);
}

/// A member of a team.
@immutable
class TeamMember {
  const TeamMember({
    required this.teamMemberId,
    required this.teamId,
    required this.userId,
    this.memberRole = MemberRole.member,
    required this.joinedAt,
    this.membershipStatus = MembershipStatus.active,
  });

  final String teamMemberId;
  final String teamId;
  final String userId;
  final MemberRole memberRole;
  final DateTime joinedAt;
  final MembershipStatus membershipStatus;

  TeamMember copyWith({
    String? teamMemberId,
    String? teamId,
    String? userId,
    MemberRole? memberRole,
    DateTime? joinedAt,
    MembershipStatus? membershipStatus,
  }) {
    return TeamMember(
      teamMemberId: teamMemberId ?? this.teamMemberId,
      teamId: teamId ?? this.teamId,
      userId: userId ?? this.userId,
      memberRole: memberRole ?? this.memberRole,
      joinedAt: joinedAt ?? this.joinedAt,
      membershipStatus: membershipStatus ?? this.membershipStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'team_member_id': teamMemberId,
        'team_id': teamId,
        'user_id': userId,
        'member_role': memberRole.value,
        'joined_at': joinedAt.toIso8601String(),
        'membership_status': membershipStatus.value,
      };

  factory TeamMember.fromJson(Map<String, dynamic> json) => TeamMember(
        teamMemberId: json['team_member_id'] as String,
        teamId: json['team_id'] as String,
        userId: json['user_id'] as String,
        memberRole:
            MemberRole.fromJson(json['member_role'] as String? ?? 'member'),
        joinedAt: DateTime.parse(json['joined_at'] as String),
        membershipStatus: MembershipStatus.fromJson(
            json['membership_status'] as String? ?? 'active'),
      );
}
