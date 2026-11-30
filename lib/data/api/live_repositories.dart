import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/booking.dart';
import '../models/payment.dart';
import '../models/player.dart';
import '../models/sport.dart';
import '../models/team.dart';
import '../models/team_member.dart';
import '../models/team_join_request.dart';
import '../models/turf.dart';
import '../models/turf_slot.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../repositories/booking_repository.dart';
import '../repositories/turf_repository.dart';
import '../repositories/team_repository.dart';
import '../views.dart';
import 'adapters.dart';
import 'sportssync_api.dart';

class ApiAuthRepository extends AuthRepository {
  ApiAuthRepository(this.api);
  final SportsSyncApi api;
  static const _storage = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  String get _sessionKey => 'sportssync.session:${api.baseUrl}';

  User? _user;
  Player? _player;

  @override
  User? get currentUser => _user;
  @override
  bool get isLoggedIn => _user != null;
  @override
  Player? get currentPlayer => _player;

  Future<T?> _withStorage<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on Exception {
      return null;
    } on UnsupportedError {
      return null;
    }
  }

  User _setUser(Map<String, dynamic> row) {
    final user = apiUser(row);
    _user = user;
    _player = user.role == UserRole.player ? apiPlayer(row) : null;
    return user;
  }

  @override
  Future<void> restoreSession() async {
    final saved = await _withStorage(() => _storage.read(key: _sessionKey));
    if (saved == null || saved.isEmpty) return;
    api.token = saved;
    try {
      final result = await api.get('/auth/me');
      _setUser(object(result['user']));
    } on ApiException catch (error) {
      api.token = null;
      if (error.status != 401 && error.status != 403) rethrow;
      await _withStorage(() => _storage.delete(key: _sessionKey));
    }
  }

  @override
  Future<User> login(String email, String password) async {
    final result = await api.post('/auth/login', {
      'email': email,
      'password': password,
    });
    final token = result['token'] as String;
    api.token = token;
    final user = _setUser(object(result['user']));
    await _withStorage(() => _storage.write(key: _sessionKey, value: token));
    return user;
  }

  @override
  Future<User> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? preferredSport,
    SkillLevel skillLevel = SkillLevel.intermediate,
    String city = '',
  }) async {
    final result = await api.post('/auth/register', {
      'full_name': fullName,
      'email': email,
      'phone_number': phone,
      'password': password,
      'role': role.value,
      'preferred_sport': preferredSport,
      'city': city,
    });
    // Registration UI explicitly sends the player to sign in.
    return apiUser(object(result['user']));
  }

  @override
  Future<void> logout() async {
    final revoke = api.token == null ? null : api.post('/auth/logout', {});
    api.token = null;
    _user = null;
    _player = null;
    final clearStorage = _withStorage(() => _storage.delete(key: _sessionKey));
    try {
      await revoke;
    } on ApiException {
      // The session on this device is cleared even if Flask is unreachable.
    } finally {
      await clearStorage;
    }
  }

  @override
  Future<void> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? city,
    String? preferredSport,
    SkillLevel? skillLevel,
    String? bio,
    String? profileImage,
  }) async {
    final patch = <String, dynamic>{};
    if (fullName != null) patch['full_name'] = fullName;
    if (phoneNumber != null) patch['phone_number'] = phoneNumber;
    if (city != null) patch['city'] = city;
    if (preferredSport != null) patch['preferred_sport'] = preferredSport;
    if (skillLevel != null) patch['skill_level'] = skillLevel.value;
    if (bio != null) patch['bio'] = bio;
    if (profileImage != null) patch['profile_image'] = profileImage;
    if (patch.isEmpty) return;
    final token = api.token;
    final row = object((await api.patch('/auth/me', patch))['user']);
    if (api.token == token) _setUser(row);
  }
}

class ApiTurfRepository extends TurfRepository {
  ApiTurfRepository(this.api, [this.auth]);
  final SportsSyncApi api;
  final ApiAuthRepository? auth;
  List<Sport>? _sports;

  @override
  Future<List<Sport>> getSports() async => _sports ??= objects(
    (await api.get('/turfs/sports'))['sports'],
  ).map(apiSport).toList();

  @override
  Future<List<TurfView>> getTurfs({
    String? sportId,
    String? city,
    String? query,
  }) async {
    final params = <String, String>{};
    if (sportId != null && sportId.isNotEmpty) params['sport_id'] = sportId;
    if (city != null && city.isNotEmpty) params['city'] = city;
    if (query != null && query.isNotEmpty) params['q'] = query;
    final path = Uri(
      path: auth?.currentUser?.role == UserRole.admin
          ? '/turfs/owned'
          : '/turfs',
      queryParameters: params.isEmpty ? null : params,
    ).toString();
    final rows = objects((await api.get(path))['turfs']);
    final sports = await getSports();
    return rows.map((row) => apiTurfView(row, sports)).toList();
  }

  @override
  Future<TurfView> getTurf(String id) async => apiTurfView(
    object(
      (await api.get(
        auth?.currentUser?.role == UserRole.admin
            ? '/turfs/owned/$id'
            : '/turfs/$id',
      ))['turf'],
    ),
    await getSports(),
  );

  @override
  Future<TurfSlot> getSlot(String slotId) async =>
      apiSlot(object((await api.get('/turfs/slots/$slotId'))['slot']));

  @override
  Future<List<TurfSlot>> getSlots(
    String turfId,
    DateTime date, {
    String? sportId,
  }) async {
    if (sportId == null) {
      final venue = await getTurf(turfId);
      final groups = await Future.wait(
        venue.sports.map((s) => getSlots(turfId, date, sportId: s.sportId)),
      );
      return groups.expand((group) => group).toList()
        ..sort((a, b) => a.startTime.compareTo(b.startTime));
    }
    final day = date.toIso8601String().substring(0, 10);
    final path =
        '/turfs/$turfId/slots?date=$day&sport_id=${Uri.encodeQueryComponent(sportId)}';
    return objects((await api.get(path))['slots']).map(apiSlot).toList();
  }

  @override
  Future<List<TurfSlot>> getSlotsForDate(DateTime date) async {
    final venues = await getTurfs();
    final groups = await Future.wait(
      venues.map((venue) => getSlots(venue.turf.turfId, date)),
    );
    return groups.expand((group) => group).toList();
  }

  @override
  Future<Turf> createTurf({
    required String turfName,
    required String description,
    required String address,
    required String city,
    required int openingTime,
    required int closingTime,
    required List<String> sportIds,
    required List<String> imageAssets,
    required String adminId,
  }) async => apiTurf(
    object(
      (await api.post('/turfs', {
        'turf_name': turfName,
        'description': description,
        'address': address,
        'city': city,
        'opening_time': _clock(openingTime),
        'closing_time': _clock(closingTime),
        'sport_ids': sportIds,
      }))['turf'],
    ),
  );

  @override
  Future<Turf> updateTurf(
    String id, {
    String? turfName,
    String? description,
    String? address,
    String? city,
    int? openingTime,
    int? closingTime,
    TurfStatus? turfStatus,
    List<String>? sportIds,
  }) async {
    final patch = <String, dynamic>{};
    if (turfName != null) patch['turf_name'] = turfName;
    if (description != null) patch['description'] = description;
    if (address != null) patch['address'] = address;
    if (city != null) patch['city'] = city;
    if (openingTime != null) patch['opening_time'] = _clock(openingTime);
    if (closingTime != null) patch['closing_time'] = _clock(closingTime);
    if (turfStatus != null) patch['turf_status'] = turfStatus.value;
    if (sportIds != null) patch['sport_ids'] = sportIds;
    return apiTurf(object((await api.patch('/turfs/$id', patch))['turf']));
  }

  @override
  Future<void> deleteTurf(String id) async =>
      throw const TurfException('Deactivate the venue instead of deleting it');

  @override
  Future<TurfSlot> createSlot({
    required String turfId,
    required String sportId,
    required DateTime slotDate,
    required int startTime,
    required int endTime,
    required double price,
  }) async => apiSlot(
    object(
      (await api.post('/turfs/$turfId/slots', {
        'date': slotDate.toIso8601String().substring(0, 10),
        'sport_id': sportId,
        'start_time': _clock(startTime),
        'end_time': _clock(endTime),
        'price_paise': (price * 100).round(),
      }))['slot'],
    ),
  );

  @override
  Future<TurfSlot> toggleBlockSlot(String slotId) async {
    final slot = await getSlot(slotId);
    final status = slot.slotStatus == SlotStatus.blocked
        ? 'available'
        : 'blocked';
    return apiSlot(
      object(
        (await api.patch('/turfs/${slot.turfId}/slots/$slotId', {
          'slot_status': status,
        }))['slot'],
      ),
    );
  }

  @override
  Future<int> generateSlots({
    required String turfId,
    required String sportId,
    required DateTime date,
    required int startHour,
    required int endHour,
    required double price,
  }) async {
    if (startHour >= endHour || endHour > 23 || price < 1) {
      throw const TurfException('Check the slot hours and minimum ₹1 price');
    }
    final existing = await getSlots(turfId, date, sportId: sportId);
    var created = 0;
    for (var hour = startHour; hour < endHour; hour++) {
      if (existing.any(
        (slot) => slot.startTime == hour && slot.endTime == hour + 1,
      )) {
        continue;
      }
      await createSlot(
        turfId: turfId,
        sportId: sportId,
        slotDate: date,
        startTime: hour,
        endTime: hour + 1,
        price: price,
      );
      created++;
    }
    return created;
  }

  String _clock(int hour) => '${hour.toString().padLeft(2, '0')}:00';
}

class ApiBookingRepository extends BookingRepository {
  ApiBookingRepository(this.api, this.turfs, this.auth);
  final SportsSyncApi api;
  final ApiTurfRepository turfs;
  final ApiAuthRepository auth;

  Future<BookingView> _view(Map<String, dynamic> row) async {
    final slots = objects(row['slots']);
    final slot = slots.isEmpty ? null : apiSlot(slots.first);
    Turf? turf;
    if (slot != null) {
      try {
        turf = (await turfs.getTurf(slot.turfId)).turf;
      } on ApiException catch (error) {
        if (error.status != 404) rethrow;
      }
    }
    final sports = await turfs.getSports();
    final contributions = objects(row['contributions']);
    final own = contributions
        .where((c) => c['user_id'] == auth.currentUser?.userId)
        .firstOrNull;
    final contribution = own == null
        ? null
        : BookingContribution(
            amount: (own['amount_paise'] as num).toDouble() / 100,
            status: own['contribution_status'] as String,
          );
    final paymentId = own?['razorpay_payment_id'] as String?;
    final payment = paymentId == null
        ? null
        : Payment(
            paymentId: paymentId,
            bookingId: row['booking_id'] as String,
            amount: contribution!.amount,
            paymentMethod: PaymentMethod.online,
            paymentStatus: contribution.status == 'refunded'
                ? PaymentStatus.refunded
                : PaymentStatus.success,
            transactionNo: paymentId,
            paymentDate:
                DateTime.tryParse(own!['paid_at'] as String? ?? '') ??
                DateTime.now(),
          );
    return BookingView(
      booking: apiBooking(row),
      slot: slot,
      turf: turf,
      sport: slot == null
          ? null
          : sports.where((s) => s.sportId == slot.sportId).firstOrNull,
      payment: payment,
      contribution: contribution,
      contributionCount: contributions.length,
      paidContributionCount: contributions
          .where((c) => c['contribution_status'] == 'paid')
          .length,
      hasPendingRefund: contributions.any(
        (c) => c['contribution_status'] == 'refund_due',
      ),
      player: null,
      playerUser: null,
      slotIds: slots.map((s) => s['slot_id'] as String).toList(),
      canPay: contribution?.status == 'unpaid',
      canCancel: row['player_user_id'] == auth.currentUser?.userId,
    );
  }

  @override
  Future<List<BookingView>> getMyBookings(String playerId) async {
    final rows = objects((await api.get('/bookings'))['bookings']);
    return Future.wait(rows.map(_view));
  }

  @override
  Future<List<BookingView>> getAllBookings() => getMyBookings('');

  @override
  Future<BookingView> getBooking(String bookingId) async =>
      _view(object((await api.get('/bookings/$bookingId'))['booking']));

  @override
  Future<Booking> cancel(String bookingId, String reason) async {
    final row = object(
      (await api.post('/bookings/$bookingId/cancel', {
        'reason': reason,
      }))['booking'],
    );
    return apiBooking(row);
  }
}

class ApiTeamRepository extends TeamRepository {
  ApiTeamRepository(this.api, this.turfs, this.auth);
  final SportsSyncApi api;
  final ApiTurfRepository turfs;
  final ApiAuthRepository auth;
  final Map<String, String> _requestTeams = {};

  Team _team(Map<String, dynamic> row) => Team(
    teamId: row['team_id'] as String,
    createdBy: row['created_by'] as String,
    sportId: row['sport_id'] as String,
    teamName: row['team_name'] as String,
    description: row['description'] as String? ?? '',
    requiredPlayers: (row['required_players'] as num).toInt(),
    teamStatus: TeamStatus.fromJson(row['team_status'] as String? ?? 'open'),
    createdDate: DateTime.parse(row['created_at'] as String),
  );

  TeamMember _member(String teamId, Map<String, dynamic> row) => TeamMember(
    teamMemberId: '${teamId}_${row['user_id']}',
    teamId: teamId,
    userId: row['user_id'] as String,
    memberRole: MemberRole.fromJson(row['member_role'] as String? ?? 'member'),
    joinedAt: DateTime.parse(row['joined_at'] as String),
    membershipStatus: MembershipStatus.fromJson(
      row['membership_status'] as String? ?? 'active',
    ),
  );

  User _memberUser(Map<String, dynamic> row) => User(
    userId: row['user_id'] as String,
    fullName:
        row['full_name'] as String? ??
        row['requester_name'] as String? ??
        'Player',
    email: '',
    phoneNumber: '',
    passwordHash: '',
    role: UserRole.player,
    registrationDate: DateTime.now(),
  );

  TeamJoinRequest _request(Map<String, dynamic> row) {
    final request = TeamJoinRequest(
      requestId: row['request_id'] as String,
      teamId: row['team_id'] as String,
      playerId: row['user_id'] as String,
      message: row['message'] as String? ?? '',
      requestStatus: RequestStatus.fromJson(
        row['request_status'] as String? ?? 'pending',
      ),
      requestedAt: DateTime.parse(row['requested_at'] as String),
      respondedAt: row['responded_at'] == null
          ? null
          : DateTime.parse(row['responded_at'] as String),
    );
    _requestTeams[request.requestId] = request.teamId;
    return request;
  }

  Future<TeamView> _view(
    Map<String, dynamic> row, {
    bool withRequests = false,
  }) async {
    final team = _team(row);
    final sports = await turfs.getSports();
    final membersRaw = objects(row['members']);
    final members = membersRaw.map((m) => _member(team.teamId, m)).toList();
    final users = membersRaw.map(_memberUser).toList();
    final captainIndex = members.indexWhere(
      (m) => m.memberRole == MemberRole.captain,
    );
    final captain = captainIndex < 0 ? null : users[captainIndex];
    final requestsRaw =
        withRequests && team.createdBy == auth.currentUser?.userId
        ? objects((await api.get('/teams/${team.teamId}/requests'))['requests'])
        : <Map<String, dynamic>>[];
    final pendingRaw = requestsRaw
        .where((r) => r['request_status'] == 'pending')
        .toList();
    return TeamView(
      team: team,
      sport: sports.firstWhere((s) => s.sportId == team.sportId),
      members: members,
      memberUsers: users,
      captain: captain,
      pendingRequests: pendingRaw.map(_request).toList(),
      requesterUsers: {
        for (final r in pendingRaw) r['user_id'] as String: _memberUser(r),
      },
    );
  }

  @override
  Future<List<TeamView>> getTeams({String? sportId, String? query}) async {
    final path = sportId == null
        ? '/teams'
        : '/teams?sport_id=${Uri.encodeQueryComponent(sportId)}';
    final rows = objects((await api.get(path))['teams']);
    final q = query?.trim().toLowerCase();
    final filtered = rows.where(
      (row) =>
          q == null ||
          q.isEmpty ||
          (row['team_name'] as String).toLowerCase().contains(q) ||
          (row['description'] as String? ?? '').toLowerCase().contains(q),
    );
    return Future.wait(filtered.map((row) => _view(row)));
  }

  @override
  Future<TeamView> getTeam(String teamId) async => _view(
    object((await api.get('/teams/$teamId'))['team']),
    withRequests: true,
  );

  @override
  Future<List<TeamMember>> getMembers(String teamId) async =>
      (await getTeam(teamId)).members;

  @override
  Future<List<TeamView>> getTeamsForPlayer(String playerId) async =>
      (await getTeams())
          .where((v) => v.members.any((m) => m.userId == playerId))
          .toList();

  @override
  Future<List<TeamJoinRequest>> getJoinRequests(String teamId) async => objects(
    (await api.get('/teams/$teamId/requests'))['requests'],
  ).where((r) => r['request_status'] == 'pending').map(_request).toList();

  @override
  Future<Team> createTeam({
    required String teamName,
    required String sportId,
    required int requiredPlayers,
    required String description,
    required String creatorPlayerId,
  }) async => _team(
    object(
      (await api.post('/teams', {
        'team_name': teamName,
        'sport_id': sportId,
        'required_players': requiredPlayers,
        'description': description,
      }))['team'],
    ),
  );

  @override
  Future<Team> updateTeam({
    required String teamId,
    required String actorUserId,
    required String name,
    required String description,
    required int requiredPlayers,
  }) async => _team(
    object(
      (await api.patch('/teams/${Uri.encodeComponent(teamId)}', {
        'team_name': name.trim(),
        'description': description.trim(),
        'required_players': requiredPlayers,
      }))['team'],
    ),
  );

  @override
  Future<void> removeMember({
    required String teamId,
    required String memberUserId,
    required String actorUserId,
  }) async {
    await api.delete(
      '/teams/${Uri.encodeComponent(teamId)}/members/${Uri.encodeComponent(memberUserId)}',
    );
  }

  @override
  Future<TeamJoinRequest> sendJoinRequest({
    required String teamId,
    required String playerId,
    required String message,
  }) async => _request(
    object(
      (await api.post('/teams/$teamId/requests', {
        'message': message,
      }))['request'],
    ),
  );

  @override
  Future<TeamJoinRequest> respondToRequest(
    String requestId,
    bool accept,
  ) async {
    final teamId = _requestTeams[requestId];
    if (teamId == null) {
      throw const TeamException('Reload the join requests and try again');
    }
    return _request(
      object(
        (await api.post('/teams/$teamId/requests/$requestId/decision', {
          'decision': accept ? 'accepted' : 'rejected',
        }))['request'],
      ),
    );
  }
}
