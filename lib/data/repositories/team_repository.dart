import 'package:uuid/uuid.dart';

import '../models/team.dart';
import '../models/team_join_request.dart';
import '../models/team_member.dart';
import '../models/user.dart';
import '../mock/mock_data.dart';
import '../views.dart';

/// Thrown when a team operation fails.
class TeamException implements Exception {
  const TeamException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// In-memory team operations, backed by [MockDataStore].
class TeamRepository {
  TeamRepository({MockDataStore? store})
    : _store = store ?? MockDataStore.instance;

  final MockDataStore _store;
  static const _uuid = Uuid();

  /// Teams filtered by sport and name query.
  Future<List<TeamView>> getTeams({String? sportId, String? query}) async {
    await _delay();
    if (_store.simulateError) throw const TeamException('Could not load teams');

    final q = query?.trim().toLowerCase();
    final out = <TeamView>[];
    for (final team in _store.teams) {
      if (sportId != null && team.sportId != sportId) continue;
      if (q != null &&
          q.isNotEmpty &&
          !team.teamName.toLowerCase().contains(q) &&
          !team.description.toLowerCase().contains(q)) {
        continue;
      }
      out.add(_toView(team));
    }
    return out;
  }

  Future<TeamView> getTeam(String teamId) async {
    await _delay();
    if (_store.simulateError) throw const TeamException('Could not load team');

    final team = _store.teamById(teamId);
    if (team == null) throw const TeamException('Team not found');
    return _toView(team);
  }

  /// Active members of a team.
  Future<List<TeamMember>> getMembers(String teamId) async {
    await _delay();
    if (_store.simulateError) {
      throw const TeamException('Could not load members');
    }

    return _store.teamMembers
        .where(
          (m) =>
              m.teamId == teamId &&
              m.membershipStatus == MembershipStatus.active,
        )
        .toList();
  }

  /// Teams a player belongs to (or created).
  Future<List<TeamView>> getTeamsForPlayer(String playerId) async {
    await _delay();
    if (_store.simulateError) throw const TeamException('Could not load teams');

    final player = _store.playerById(playerId);
    final userId = player?.userId;
    final out = <TeamView>[];
    for (final team in _store.teams) {
      final isMember = _store.teamMembers.any(
        (m) =>
            m.teamId == team.teamId &&
            m.userId == userId &&
            m.membershipStatus == MembershipStatus.active,
      );
      if (team.createdBy == playerId || isMember) {
        out.add(_toView(team));
      }
    }
    return out;
  }

  /// Pending join requests for a team (captain view).
  Future<List<TeamJoinRequest>> getJoinRequests(String teamId) async {
    await _delay();
    if (_store.simulateError) {
      throw const TeamException('Could not load requests');
    }

    return _store.joinRequests
        .where(
          (r) => r.teamId == teamId && r.requestStatus == RequestStatus.pending,
        )
        .toList();
  }

  Future<Team> createTeam({
    required String teamName,
    required String sportId,
    required int requiredPlayers,
    required String description,
    required String creatorPlayerId,
  }) async {
    await _delay();
    if (_store.simulateError) {
      throw const TeamException('Could not create team');
    }

    final team = Team(
      teamId: _uuid.v4(),
      createdBy: creatorPlayerId,
      sportId: sportId,
      teamName: teamName.trim(),
      description: description.trim(),
      requiredPlayers: requiredPlayers,
      teamStatus: TeamStatus.open,
      createdDate: DateTime.now(),
    );
    _store.teams.add(team);

    // The creator becomes the captain.
    final creator = _store.playerById(creatorPlayerId);
    if (creator != null) {
      _store.teamMembers.add(
        TeamMember(
          teamMemberId: _uuid.v4(),
          teamId: team.teamId,
          userId: creator.userId,
          memberRole: MemberRole.captain,
          joinedAt: DateTime.now(),
          membershipStatus: MembershipStatus.active,
        ),
      );
    }
    return team;
  }

  Future<Team> updateTeam({
    required String teamId,
    required String actorUserId,
    required String name,
    required String description,
    required int requiredPlayers,
  }) async {
    await _delay();
    if (_store.simulateError) {
      throw const TeamException('Could not update team');
    }

    final index = _captainedTeamIndex(teamId, actorUserId);
    final activeCount = _store.teamMembers
        .where(
          (member) =>
              member.teamId == teamId &&
              member.membershipStatus == MembershipStatus.active,
        )
        .length;
    final trimmedName = name.trim();
    final trimmedDescription = description.trim();
    if (trimmedName.isEmpty ||
        trimmedName.length > 120 ||
        trimmedDescription.length > 1000) {
      throw const TeamException('Enter a valid team name and description');
    }
    if (requiredPlayers < 2 ||
        requiredPlayers > 99 ||
        requiredPlayers < activeCount) {
      throw const TeamException(
        'Team size must be 2–99 and include all active members',
      );
    }

    final team = _store.teams[index];
    final updated = team.copyWith(
      teamName: trimmedName,
      description: trimmedDescription,
      requiredPlayers: requiredPlayers,
      teamStatus: team.teamStatus == TeamStatus.closed
          ? TeamStatus.closed
          : requiredPlayers == activeCount
          ? TeamStatus.full
          : TeamStatus.open,
    );
    _store.teams[index] = updated;
    return updated;
  }

  Future<void> removeMember({
    required String teamId,
    required String memberUserId,
    required String actorUserId,
  }) async {
    await _delay();
    if (_store.simulateError) {
      throw const TeamException('Could not remove member');
    }

    final teamIndex = _captainedTeamIndex(teamId, actorUserId);
    if (memberUserId == actorUserId) {
      throw const TeamException('The captain cannot remove themself');
    }
    final memberIndex = _store.teamMembers.indexWhere(
      (member) =>
          member.teamId == teamId &&
          member.userId == memberUserId &&
          member.memberRole == MemberRole.member &&
          member.membershipStatus == MembershipStatus.active,
    );
    if (memberIndex < 0) throw const TeamException('Active member not found');
    _store.teamMembers[memberIndex] = _store.teamMembers[memberIndex].copyWith(
      membershipStatus: MembershipStatus.left,
    );

    final team = _store.teams[teamIndex];
    if (team.teamStatus == TeamStatus.full) {
      _store.teams[teamIndex] = team.copyWith(teamStatus: TeamStatus.open);
    }
  }

  int _captainedTeamIndex(String teamId, String actorUserId) {
    final index = _store.teams.indexWhere((team) => team.teamId == teamId);
    if (index < 0) throw const TeamException('Team not found');
    final captain = _store.teamMembers.any(
      (member) =>
          member.teamId == teamId &&
          member.userId == actorUserId &&
          member.memberRole == MemberRole.captain &&
          member.membershipStatus == MembershipStatus.active,
    );
    if (!captain) {
      throw const TeamException('Only the captain can manage this team');
    }
    return index;
  }

  Future<TeamJoinRequest> sendJoinRequest({
    required String teamId,
    required String playerId,
    required String message,
  }) async {
    await _delay();
    if (_store.simulateError) {
      throw const TeamException('Could not send request');
    }

    final team = _store.teamById(teamId);
    if (team == null) throw const TeamException('Team not found');
    if (team.teamStatus == TeamStatus.full) {
      throw const TeamException('This team is full');
    }
    if (team.teamStatus == TeamStatus.closed) {
      throw const TeamException('This team is not accepting new players');
    }
    // No duplicate pending request from the same player.
    if (_store.joinRequests.any(
      (r) =>
          r.teamId == teamId &&
          r.playerId == playerId &&
          r.requestStatus == RequestStatus.pending,
    )) {
      throw const TeamException(
        'You already have a pending request to this team',
      );
    }

    final request = TeamJoinRequest(
      requestId: _uuid.v4(),
      teamId: teamId,
      playerId: playerId,
      message: message.trim(),
      requestStatus: RequestStatus.pending,
      requestedAt: DateTime.now(),
    );
    _store.joinRequests.add(request);
    return request;
  }

  /// Accepts or rejects a join request. Accepting adds a TeamMember and
  /// flips the team to `full` when it reaches `requiredPlayers`.
  Future<TeamJoinRequest> respondToRequest(
    String requestId,
    bool accept,
  ) async {
    await _delay();
    if (_store.simulateError) throw const TeamException('Could not respond');

    final idx = _store.joinRequests.indexWhere((r) => r.requestId == requestId);
    if (idx < 0) throw const TeamException('Request not found');
    final request = _store.joinRequests[idx];

    if (accept) {
      final player = _store.playerById(request.playerId);
      if (player != null) {
        _store.teamMembers.add(
          TeamMember(
            teamMemberId: _uuid.v4(),
            teamId: request.teamId,
            userId: player.userId,
            memberRole: MemberRole.member,
            joinedAt: DateTime.now(),
            membershipStatus: MembershipStatus.active,
          ),
        );
      }
      // Team may now be full.
      final teamIdx = _store.teams.indexWhere(
        (t) => t.teamId == request.teamId,
      );
      if (teamIdx >= 0) {
        final team = _store.teams[teamIdx];
        final active = _store.teamMembers
            .where(
              (m) =>
                  m.teamId == team.teamId &&
                  m.membershipStatus == MembershipStatus.active,
            )
            .length;
        if (active >= team.requiredPlayers) {
          _store.teams[teamIdx] = team.copyWith(teamStatus: TeamStatus.full);
        }
      }
    }

    final updated = request.copyWith(
      requestStatus: accept ? RequestStatus.accepted : RequestStatus.rejected,
      respondedAt: DateTime.now(),
    );
    _store.joinRequests[idx] = updated;
    return updated;
  }

  TeamView _toView(Team team) {
    final sport = _store.sportById(team.sportId);
    final members =
        _store.teamMembers
            .where(
              (m) =>
                  m.teamId == team.teamId &&
                  m.membershipStatus == MembershipStatus.active,
            )
            .toList()
          ..sort((a, b) {
            if (a.memberRole == MemberRole.captain) return -1;
            if (b.memberRole == MemberRole.captain) return 1;
            return a.joinedAt.compareTo(b.joinedAt);
          });
    final memberUsers = members
        .map((m) => _store.userById(m.userId))
        .whereType<User>()
        .toList();
    final captainMember = members.firstWhere(
      (m) => m.memberRole == MemberRole.captain,
      orElse: () => members.first,
    );
    final captainUser = _store.userById(captainMember.userId);

    final pending = _store.joinRequests
        .where(
          (r) =>
              r.teamId == team.teamId &&
              r.requestStatus == RequestStatus.pending,
        )
        .toList();
    final requesterUsers = <String, User>{};
    for (final r in pending) {
      final p = _store.playerById(r.playerId);
      final u = p == null ? null : _store.userById(p.userId);
      if (u != null) requesterUsers[r.playerId] = u;
    }

    return TeamView(
      team: team,
      sport: sport ?? _store.sports.first,
      members: members,
      memberUsers: memberUsers,
      captain: captainUser,
      pendingRequests: pending,
      requesterUsers: requesterUsers,
    );
  }

  Future<void> _delay() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
}
