import 'package:flutter/foundation.dart';

/// Status of a join request.
enum RequestStatus {
  pending('pending'),
  accepted('accepted'),
  rejected('rejected');

  const RequestStatus(this.value);

  final String value;

  static RequestStatus fromJson(String v) => RequestStatus.values
      .firstWhere((e) => e.value == v, orElse: () => pending);
}

/// A player's request to join a team.
@immutable
class TeamJoinRequest {
  const TeamJoinRequest({
    required this.requestId,
    required this.teamId,
    required this.playerId,
    this.message = '',
    this.requestStatus = RequestStatus.pending,
    required this.requestedAt,
    this.respondedAt, // nullable
  });

  final String requestId;
  final String teamId;
  final String playerId;
  final String message;
  final RequestStatus requestStatus;
  final DateTime requestedAt;
  final DateTime? respondedAt;

  TeamJoinRequest copyWith({
    String? requestId,
    String? teamId,
    String? playerId,
    String? message,
    RequestStatus? requestStatus,
    DateTime? requestedAt,
    DateTime? respondedAt,
    bool clearRespondedAt = false,
  }) {
    return TeamJoinRequest(
      requestId: requestId ?? this.requestId,
      teamId: teamId ?? this.teamId,
      playerId: playerId ?? this.playerId,
      message: message ?? this.message,
      requestStatus: requestStatus ?? this.requestStatus,
      requestedAt: requestedAt ?? this.requestedAt,
      respondedAt: clearRespondedAt ? null : (respondedAt ?? this.respondedAt),
    );
  }

  Map<String, dynamic> toJson() => {
        'request_id': requestId,
        'team_id': teamId,
        'player_id': playerId,
        'message': message,
        'request_status': requestStatus.value,
        'requested_at': requestedAt.toIso8601String(),
        'responded_at': respondedAt?.toIso8601String(),
      };

  factory TeamJoinRequest.fromJson(Map<String, dynamic> json) =>
      TeamJoinRequest(
        requestId: json['request_id'] as String,
        teamId: json['team_id'] as String,
        playerId: json['player_id'] as String,
        message: json['message'] as String? ?? '',
        requestStatus:
            RequestStatus.fromJson(json['request_status'] as String? ?? 'pending'),
        requestedAt: DateTime.parse(json['requested_at'] as String),
        respondedAt: json['responded_at'] == null
            ? null
            : DateTime.parse(json['responded_at'] as String),
      );
}
