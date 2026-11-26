import 'package:flutter/foundation.dart';

/// Skill level of a player.
enum SkillLevel {
  beginner('beginner'),
  intermediate('intermediate'),
  pro('pro');

  const SkillLevel(this.value);

  final String value;

  static SkillLevel fromJson(String v) => SkillLevel.values
      .firstWhere((e) => e.value == v, orElse: () => intermediate);
}

/// Player specialization of User.
@immutable
class Player {
  const Player({
    required this.playerId,
    required this.userId,
    this.preferredSport,
    this.skillLevel = SkillLevel.intermediate,
    this.city = '',
    this.bio = '',
  });

  final String playerId;
  final String userId;
  final String? preferredSport;
  final SkillLevel skillLevel;
  final String city;
  final String bio;

  Player copyWith({
    String? playerId,
    String? userId,
    String? preferredSport,
    SkillLevel? skillLevel,
    String? city,
    String? bio,
  }) {
    return Player(
      playerId: playerId ?? this.playerId,
      userId: userId ?? this.userId,
      preferredSport: preferredSport ?? this.preferredSport,
      skillLevel: skillLevel ?? this.skillLevel,
      city: city ?? this.city,
      bio: bio ?? this.bio,
    );
  }

  Map<String, dynamic> toJson() => {
        'player_id': playerId,
        'user_id': userId,
        'preferred_sport': preferredSport,
        'skill_level': skillLevel.value,
        'city': city,
        'bio': bio,
      };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        playerId: json['player_id'] as String,
        userId: json['user_id'] as String,
        preferredSport: json['preferred_sport'] as String?,
        skillLevel: SkillLevel.fromJson(
            json['skill_level'] as String? ?? 'intermediate'),
        city: json['city'] as String? ?? '',
        bio: json['bio'] as String? ?? '',
      );
}
