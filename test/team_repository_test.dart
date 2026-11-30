import 'package:flutter_test/flutter_test.dart';
import 'package:turf_arena/data/mock/mock_data.dart';
import 'package:turf_arena/data/models/team.dart';
import 'package:turf_arena/data/models/team_member.dart';
import 'package:turf_arena/data/repositories/team_repository.dart';

void main() {
  test(
    'captain can edit team capacity and reopen the roster by removing a member',
    () async {
      final store = MockDataStore.instance;
      final repo = TeamRepository(store: store);
      final captain = store.players.values.first;
      final member = store.players.values.firstWhere(
        (p) => p.userId != captain.userId,
      );
      final team = await repo.createTeam(
        teamName: 'Team to edit',
        sportId: store.sports.first.sportId,
        requiredPlayers: 4,
        description: '',
        creatorPlayerId: captain.playerId,
      );
      addTearDown(() {
        store.teams.removeWhere((entry) => entry.teamId == team.teamId);
        store.teamMembers.removeWhere((entry) => entry.teamId == team.teamId);
      });
      store.teamMembers.add(
        TeamMember(
          teamMemberId: 'roster-test-member',
          teamId: team.teamId,
          userId: member.userId,
          joinedAt: DateTime.now(),
        ),
      );

      final updated = await repo.updateTeam(
        teamId: team.teamId,
        actorUserId: captain.userId,
        name: ' Updated roster ',
        description: ' New description ',
        requiredPlayers: 2,
      );
      expect(updated.teamName, 'Updated roster');
      expect(updated.description, 'New description');
      expect(updated.teamStatus, TeamStatus.full);

      await expectLater(
        repo.removeMember(
          teamId: team.teamId,
          memberUserId: captain.userId,
          actorUserId: captain.userId,
        ),
        throwsA(isA<TeamException>()),
      );
      await repo.removeMember(
        teamId: team.teamId,
        memberUserId: member.userId,
        actorUserId: captain.userId,
      );

      final view = await repo.getTeam(team.teamId);
      expect(view.team.teamStatus, TeamStatus.open);
      expect(view.members.map((entry) => entry.userId), [captain.userId]);
    },
  );
}
