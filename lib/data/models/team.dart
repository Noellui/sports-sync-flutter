import 'package:flutter/foundation.dart';

/// Team lifecycle status.
enum TeamStatus {
  open('open'),
  full('full'),
  closed('closed');

  const TeamStatus(this.value);

  final String value;

  static TeamStatus fromJson(String v) => TeamStatus.values
      .firstWhere((e) => e.value == v, orElse: () => open);
}

/// A team a player creates to find a squad.
@immutable
class Team {
  const Team({
    required this.teamId,
    required this.createdBy,
    required this.sportId,
    required this.teamName,
    this.description = '',
    required this.requiredPlayers,
    this.teamStatus = TeamStatus.open,
    required this.createdDate,
  });

  final String teamId;
  final String createdBy; // player id (captain)
  final String sportId;
  final String teamName;
  final String description;
  final int requiredPlayers;
  final TeamStatus teamStatus;
  final DateTime createdDate;

  Team copyWith({
    String? teamId,
    String? createdBy,
    String? sportId,
    String? teamName,
    String? description,
    int? requiredPlayers,
    TeamStatus? teamStatus,
    DateTime? createdDate,
  }) {
    return Team(
      teamId: teamId ?? this.teamId,
      createdBy: createdBy ?? this.createdBy,
      sportId: sportId ?? this.sportId,
      teamName: teamName ?? this.teamName,
      description: description ?? this.description,
      requiredPlayers: requiredPlayers ?? this.requiredPlayers,
      teamStatus: teamStatus ?? this.teamStatus,
      createdDate: createdDate ?? this.createdDate,
    );
  }

  Map<String, dynamic> toJson() => {
        'team_id': teamId,
        'created_by': createdBy,
        'sport_id': sportId,
        'team_name': teamName,
        'description': description,
        'required_players': requiredPlayers,
        'team_status': teamStatus.value,
        'created_date': createdDate.toIso8601String(),
      };

  factory Team.fromJson(Map<String, dynamic> json) => Team(
        teamId: json['team_id'] as String,
        createdBy: json['created_by'] as String,
        sportId: json['sport_id'] as String,
        teamName: json['team_name'] as String,
        description: json['description'] as String? ?? '',
        requiredPlayers: json['required_players'] as int? ?? 8,
        teamStatus: TeamStatus.fromJson(json['team_status'] as String? ?? 'open'),
        createdDate: DateTime.parse(json['created_date'] as String),
      );
}
