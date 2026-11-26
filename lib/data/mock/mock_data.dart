import 'dart:math';

import '../models/ad.dart';
import '../models/admin.dart';
import '../models/booking.dart';
import '../models/payment.dart';
import '../models/player.dart';
import '../models/sport.dart';
import '../models/team.dart';
import '../models/team_join_request.dart';
import '../models/team_member.dart';
import '../models/turf.dart';
import '../models/turf_image.dart';
import '../models/turf_slot.dart';
import '../models/user.dart';

/// In-memory mock database for TurfArena.
///
/// Every repository operates on this single shared store, so a real API can
/// later replace each repository without touching the UI layer.
class MockDataStore {
  MockDataStore._() {
    _seed();
  }

  /// The one and only store for the app's lifetime.
  static final MockDataStore instance = MockDataStore._();

  /// When true, repository calls throw to exercise the error UI.
  /// Off by default (per build plan).
  bool simulateError = false;

  // Collections -----------------------------------------------------------
  final Map<String, User> users = {};
  final Map<String, Player> players = {};
  final Map<String, Admin> admins = {};
  final List<Sport> sports = [];
  final List<Turf> turfs = [];
  final List<TurfImage> turfImages = [];
  final Map<String, List<String>> turfSports = {};
  final List<TurfSlot> slots = [];
  final List<Booking> bookings = [];
  final List<Payment> payments = [];
  final List<Team> teams = [];
  final List<TeamJoinRequest> joinRequests = [];
  final List<TeamMember> teamMembers = [];
  final List<Ad> ads = [];

  // Lookups ----------------------------------------------------------------
  User? userById(String id) => users[id];
  User? findUserByEmail(String email) {
    for (final u in users.values) {
      if (u.email.toLowerCase() == email.toLowerCase()) return u;
    }
    return null;
  }

  Player? playerById(String id) => players[id];
  Player? playerForUser(String userId) {
    for (final p in players.values) {
      if (p.userId == userId) return p;
    }
    return null;
  }

  Admin? adminForUser(String userId) {
    for (final a in admins.values) {
      if (a.userId == userId) return a;
    }
    return null;
  }

  Sport? sportById(String id) {
    for (final s in sports) {
      if (s.sportId == id) return s;
    }
    return null;
  }

  Turf? turfById(String id) {
    for (final t in turfs) {
      if (t.turfId == id) return t;
    }
    return null;
  }

  List<TurfImage> imagesForTurf(String turfId) {
    final out = turfImages.where((i) => i.turfId == turfId).toList()
      ..sort((a, b) => (b.isPrimary ? 1 : 0) - (a.isPrimary ? 1 : 0));
    return out;
  }

  List<String> sportIdsForTurf(String turfId) =>
      turfSports[turfId] ?? const <String>[];

  TurfSlot? slotById(String id) {
    for (final s in slots) {
      if (s.slotId == id) return s;
    }
    return null;
  }

  Booking? bookingById(String id) {
    for (final b in bookings) {
      if (b.bookingId == id) return b;
    }
    return null;
  }

  Payment? paymentForBooking(String bookingId) {
    for (final p in payments) {
      if (p.bookingId == bookingId) return p;
    }
    return null;
  }

  Team? teamById(String id) {
    for (final t in teams) {
      if (t.teamId == id) return t;
    }
    return null;
  }

  TeamJoinRequest? requestById(String id) {
    for (final r in joinRequests) {
      if (r.requestId == id) return r;
    }
    return null;
  }

  Ad? adById(String id) {
    for (final a in ads) {
      if (a.adId == id) return a;
    }
    return null;
  }

  // Seeding ----------------------------------------------------------------
  void _seed() {
    final rng = Random(20261013);

    _seedUsers();
    _seedSports(rng);
    _seedTurfs(rng);
    _seedSlotsAndBookings(rng);
    _seedTeams(rng);
    _seedAds();
  }

  void _seedAds() {
    ads.add(Ad(
      adId: 'ad_1',
      title: '20% off your first booking',
      description: 'New to TurfArena? Book any slot this week and save 20%. Use code WELCOME20 at checkout.',
      imageAssets: <String>[
        'assets/images/turf_1.jpg',
        'assets/images/turf_3.jpg',
      ],
      status: AdStatus.active,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ));
    ads.add(Ad(
      adId: 'ad_2',
      title: 'Night games at Night Owl Turf',
      description: 'Floodlit 5-a-side every evening from 6 PM. Book a slot and play under the lights.',
      imageAssets: <String>[
        'assets/images/turf_5.jpg',
      ],
      status: AdStatus.active,
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ));
  }

  void _seedUsers() {
    void addUser(User u, [Player? p]) {
      users[u.userId] = u;
      if (p != null) players[p.playerId] = p;
    }

    // Demo player (the only player credentials that log in).
    addUser(
      User(
        userId: 'u_noel',
        fullName: 'Demo Player',
        email: 'player@example.com',
        phoneNumber: '+91 98765 43210',
        passwordHash: '12345',
        role: UserRole.player,
        registrationDate: DateTime(2025, 11, 2),
        accountStatus: UserStatus.active,
      ),
      Player(
        playerId: 'p1',
        userId: 'u_noel',
        preferredSport: 'Football',
        skillLevel: SkillLevel.intermediate,
        city: 'Ahmedabad',
        bio: 'Weekend striker. Always up for a 5-a-side.',
      ),
    );

    // Extra demo admin.
    addUser(
      User(
        userId: 'u_admin',
        fullName: 'Arena Admin',
        email: 'admin@example.com',
        phoneNumber: '+91 90000 00000',
        passwordHash: 'admin123',
        role: UserRole.admin,
        registrationDate: DateTime(2025, 9, 1),
        accountStatus: UserStatus.active,
      ),
    );
    admins['a1'] = Admin(
      adminId: 'a1',
      userId: 'u_admin',
      contactNo: '+91 90000 00000',
      registerDate: DateTime(2025, 9, 1),
    );

    // Six more players for teams.
    const others = <List<String>>[
      ['u_rohan', 'Rohan Patel', 'rohan.patel@example.com', 'p2', 'Football', 'pro'],
      ['u_priya', 'Priya Sharma', 'priya.sharma@example.com', 'p3', 'Cricket', 'intermediate'],
      ['u_arjun', 'Arjun Mehta', 'arjun.mehta@example.com', 'p4', 'Basketball', 'pro'],
      ['u_kavya', 'Kavya Singh', 'kavya.singh@example.com', 'p5', 'Badminton', 'beginner'],
      ['u_vikram', 'Vikram Rao', 'vikram.rao@example.com', 'p6', 'Football', 'intermediate'],
      ['u_sneha', 'Sneha Desai', 'sneha.desai@example.com', 'p7', 'Tennis', 'intermediate'],
    ];
    for (final o in others) {
      addUser(
        User(
          userId: o[0],
          fullName: o[1],
          email: o[2],
          phoneNumber: '+91 98${'12345${o[3]}678'.padRight(9, '9')}'.substring(0, 14),
          passwordHash: '12345',
          role: UserRole.player,
          registrationDate: DateTime(2025, 10, 1),
          accountStatus: UserStatus.active,
        ),
        Player(
          playerId: o[3],
          userId: o[0],
          preferredSport: o[4],
          skillLevel: SkillLevel.fromJson(o[5]),
          city: 'Ahmedabad',
          bio: '',
        ),
      );
    }
  }

  void _seedSports(Random rng) {
    final data = <List<dynamic>>[
      ['s_football', 'Football', 'The beautiful game, 5-a-side and 11-a-side.', 'assets/images/sport_football.jpg'],
      ['s_cricket', 'Cricket', 'Nets, pitch and full match setups.', 'assets/images/sport_cricket.jpg'],
      ['s_basketball', 'Basketball', 'Hardwood and outdoor hoops.', 'assets/images/sport_basketball.jpg'],
      ['s_badminton', 'Badminton', 'Fast indoor courts.', 'assets/images/sport_badminton.jpg'],
      ['s_tennis', 'Tennis', 'Clay and hard courts.', 'assets/images/sport_tennis.jpg'],
      ['s_pickleball', 'Pickleball', 'Fast-growing racquet sport.', 'assets/images/sport_basketball.jpg'],
    ];
    for (final d in data) {
      sports.add(Sport(
        sportId: d[0] as String,
        sportName: d[1] as String,
        description: d[2] as String,
        sportStatus: SportStatus.active,
        imageAsset: d[3] as String,
      ));
    }
  }

  void _seedTurfs(Random rng) {
    final data = <List<dynamic>>[
      // id, name, area, status, rating, [sports], [images], desc
      ['turf_1', 'Green Arena', 'Satellite', TurfStatus.active, 4.8,
          ['s_football', 's_cricket'], ['turf_1', 'turf_6', 'turf_3'],
          'Premium 5-a-side and 11-a-side grass with floodlights, changing rooms and on-site parking. A Satellite favourite for weekend league nights.'],
      ['turf_2', "Striker's Den", 'Bopal', TurfStatus.active, 4.6,
          ['s_football'], ['turf_6', 'turf_1', 'turf_5'],
          'Tough synthetic 11-a-side pitch built for serious training. Bopal\'s go-to for academy drills and pickup games.'],
      ['turf_3', 'Dunk Dome', 'SG Highway', TurfStatus.active, 4.4,
          ['s_basketball'], ['turf_3', 'turf_4'],
          'Indoor hardwood basketball arena on SG Highway with two regulation courts, a spectator deck and a juice bar.'],
      ['turf_4', 'Smash Court', 'Prahlad Nagar', TurfStatus.active, 4.9,
          ['s_badminton', 's_tennis'], ['turf_4', 'turf_5', 'turf_2'],
          'Six badminton courts and two hard tennis courts with pro-grade surfaces and a coaching academy on site.'],
      ['turf_5', 'Pitch Perfect', 'Maninagar', TurfStatus.active, 4.3,
          ['s_cricket', 's_football', 's_badminton'], ['turf_2', 'turf_6', 'turf_1', 'turf_3'],
          'The biggest multi-sport complex in Maninagar: cricket nets, a football pitch and badminton halls under one roof.'],
      ['turf_6', 'Night Owl Turf', 'Vastrapur', TurfStatus.maintenance, 4.2,
          ['s_football', 's_basketball'], ['turf_5', 'turf_1'],
          'Late-night turf with full floodlights and an outdoor basketball court. Currently under maintenance — reopening soon.'],
    ];

    for (final t in data) {
      final turf = Turf(
        turfId: t[0] as String,
        adminId: 'a1',
        turfName: t[1] as String,
        description: t[7] as String,
        openingTime: 6,
        closingTime: 23,
        turfStatus: t[3] as TurfStatus,
        address: '${t[2]} Road, Ahmedabad',
        city: 'Ahmedabad',
        rating: (t[4] as num).toDouble(),
      );
      turfs.add(turf);
      turfSports[turf.turfId] = (t[5] as List).cast<String>();

      final images = (t[6] as List).cast<String>();
      for (int i = 0; i < images.length; i++) {
        turfImages.add(TurfImage(
          imageId: '${turf.turfId}_img$i',
          turfId: turf.turfId,
          imageUrl: 'assets/images/${images[i]}.jpg',
          isPrimary: i == 0,
          uploadedAt: DateTime(2025, 12, i + 1),
        ));
      }
    }
  }

  DateTime _day(int offset) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + offset);
  }

  DateTime _at(int dayOffset, int hour) {
    final d = _day(dayOffset);
    return DateTime(d.year, d.month, d.day, hour);
  }

  double _priceFor(String sportId, int hour, DateTime date) {
    double base = 800;
    switch (sportId) {
      case 's_football':
        base = 800;
        break;
      case 's_cricket':
        base = 1000;
        break;
      case 's_basketball':
        base = 900;
        break;
      case 's_badminton':
        base = 600;
        break;
      case 's_tennis':
        base = 1200;
        break;
      case 's_pickleball':
        base = 700;
        break;
    }
    var p = base;
    if (hour >= 18 && hour <= 21) p *= 1.6; // evening peak 6-9 PM
    final wd = date.weekday;
    if (wd == 6 || wd == 7) p *= 1.25; // weekend
    p += (rand.nextDouble() * 100);
    p = (p / 50).round() * 50;
    if (p < 600) p = 600;
    if (p > 1800) p = 1800;
    return p;
  }

  bool _slotExists(String turfId, String sportId, DateTime date, int hour) {
    for (final s in slots) {
      if (s.turfId == turfId &&
          s.sportId == sportId &&
          s.startTime == hour &&
          _sameDay(s.slotDate, date)) {
        return true;
      }
    }
    return false;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _seedSlotsAndBookings(Random rng) {
    _rng = rng;

    // Dedicated slots for the demo player's bookings (added before the
    // 7-day sweep so the sweep skips these exact hours).
    TurfSlot mkSlot(
      String id,
      String turfId,
      String sportId,
      int dayOffset,
      int hour,
      double price,
      SlotStatus status,
    ) {
      final s = TurfSlot(
        slotId: id,
        turfId: turfId,
        sportId: sportId,
        slotDate: _at(dayOffset, hour),
        startTime: hour,
        endTime: hour + 1,
        price: price,
        slotStatus: status,
      );
      slots.add(s);
      return s;
    }

    // 2 upcoming (confirmed), 3 completed, 1 cancelled (refunded).
    mkSlot('slot_up1', 'turf_1', 's_football', 1, 19, 1300, SlotStatus.booked);
    mkSlot('slot_up2', 'turf_2', 's_football', 2, 18, 1400, SlotStatus.booked);
    mkSlot('slot_c1', 'turf_1', 's_football', -2, 20, 1300, SlotStatus.booked);
    mkSlot('slot_c2', 'turf_5', 's_cricket', -4, 21, 1200, SlotStatus.booked);
    mkSlot('slot_c3', 'turf_2', 's_football', -6, 19, 1300, SlotStatus.booked);
    mkSlot('slot_x1', 'turf_6', 's_basketball', -1, 17, 900, SlotStatus.available);

    // 7-day sweep for browsing.
    for (int d = 0; d < 7; d++) {
      final date = _day(d);
      for (final turf in turfs) {
        for (final sportId in turfSports[turf.turfId] ?? const <String>[]) {
          for (int h = turf.openingTime; h < turf.closingTime; h++) {
            if (_slotExists(turf.turfId, sportId, date, h)) continue;
            final price = _priceFor(sportId, h, date);
            final status =
                rng.nextDouble() < 0.30 ? SlotStatus.booked : SlotStatus.available;
            slots.add(TurfSlot(
              slotId: '${turf.turfId}_${sportId}_${date.year}${date.month}${date.day}_$h',
              turfId: turf.turfId,
              sportId: sportId,
              slotDate: DateTime(date.year, date.month, date.day, h),
              startTime: h,
              endTime: h + 1,
              price: price,
              slotStatus: status,
            ));
          }
        }
      }
    }

    // Bookings + payments for the demo player (p1).
    void mkBooking(
      String bid,
      String slotId,
      String status,
      String method,
      String payStatus,
      String txn,
      int dayOffset,
      int hour,
      String? cancelReason,
    ) {
      final slot = slotById(slotId)!;
      final amount = slot.price;
      final b = Booking(
        bookingId: bid,
        playerId: 'p1',
        slotId: slotId,
        bookingDate: _at(dayOffset, hour),
        bookingAmount: amount,
        bookingStatus: BookingStatus.fromJson(status),
        cancellationReason: cancelReason,
      );
      bookings.add(b);
      payments.add(Payment(
        paymentId: 'pay_$bid',
        bookingId: bid,
        amount: amount,
        paymentMethod: PaymentMethod.fromJson(method),
        paymentStatus: PaymentStatus.fromJson(payStatus),
        transactionNo: txn,
        paymentDate: _at(dayOffset, hour),
      ));
    }

    mkBooking('bk_1', 'slot_up1', 'confirmed', 'upi', 'success', 'TXN8F3A92KD', 1, 19, null);
    mkBooking('bk_2', 'slot_up2', 'confirmed', 'card', 'success', 'TXN2B7C41PL', 2, 18, null);
    mkBooking('bk_3', 'slot_c1', 'completed', 'upi', 'success', 'TXN5D1E88QW', -2, 20, null);
    mkBooking('bk_4', 'slot_c2', 'completed', 'wallet', 'success', 'TXN9R4T77MN', -4, 21, null);
    mkBooking('bk_5', 'slot_c3', 'completed', 'card', 'success', 'TXN3H6V22ZX', -6, 19, null);
    mkBooking('bk_6', 'slot_x1', 'cancelled', 'upi', 'refunded', 'TXN7K2L90BC', -1, 17, 'Rain forecast');
  }

  void _seedTeams(Random rng) {
    void mkMember(String teamId, String userId, MemberRole role, int daysAgo) {
      teamMembers.add(TeamMember(
        teamMemberId: 'tm_${teamId}_$userId',
        teamId: teamId,
        userId: userId,
        memberRole: role,
        joinedAt: _day(-daysAgo),
        membershipStatus: MembershipStatus.active,
      ));
    }

    // Team 1: open (5/8)
    teams.add(Team(
      teamId: 'team_1',
      createdBy: 'p2',
      sportId: 's_football',
      teamName: 'Sunday Strikers',
      description: 'Casual 5-a-side every Sunday at Green Arena. All levels welcome.',
      requiredPlayers: 8,
      teamStatus: TeamStatus.open,
      createdDate: _day(-30),
    ));
    mkMember('team_1', 'u_rohan', MemberRole.captain, 30);
    mkMember('team_1', 'u_priya', MemberRole.member, 25);
    mkMember('team_1', 'u_arjun', MemberRole.member, 20);
    mkMember('team_1', 'u_kavya', MemberRole.member, 14);
    mkMember('team_1', 'u_vikram', MemberRole.member, 7);

    // Team 2: open (4/11)
    teams.add(Team(
      teamId: 'team_2',
      createdBy: 'p3',
      sportId: 's_cricket',
      teamName: 'Cricket Crusaders',
      description: 'Weekend cricket at Pitch Perfect. Looking for a couple more batters.',
      requiredPlayers: 11,
      teamStatus: TeamStatus.open,
      createdDate: _day(-45),
    ));
    mkMember('team_2', 'u_priya', MemberRole.captain, 45);
    mkMember('team_2', 'u_sneha', MemberRole.member, 40);
    mkMember('team_2', 'u_kavya', MemberRole.member, 30);
    mkMember('team_2', 'u_rohan', MemberRole.member, 10);

    // Team 3: full (5/5)
    teams.add(Team(
      teamId: 'team_3',
      createdBy: 'p4',
      sportId: 's_basketball',
      teamName: 'Dunk Squad',
      description: 'Competitive 5s at Dunk Dome. Pro-level only, no drop-ins.',
      requiredPlayers: 5,
      teamStatus: TeamStatus.full,
      createdDate: _day(-60),
    ));
    mkMember('team_3', 'u_arjun', MemberRole.captain, 60);
    mkMember('team_3', 'u_kavya', MemberRole.member, 50);
    mkMember('team_3', 'u_vikram', MemberRole.member, 40);
    mkMember('team_3', 'u_sneha', MemberRole.member, 30);
    mkMember('team_3', 'u_rohan', MemberRole.member, 20);

    // Team 4: closed (2/4)
    teams.add(Team(
      teamId: 'team_4',
      createdBy: 'p5',
      sportId: 's_badminton',
      teamName: 'Smash Masters',
      description: 'Badminton doubles at Smash Court. Squad is locked in for the season.',
      requiredPlayers: 4,
      teamStatus: TeamStatus.closed,
      createdDate: _day(-20),
    ));
    mkMember('team_4', 'u_kavya', MemberRole.captain, 20);
    mkMember('team_4', 'u_vikram', MemberRole.member, 15);

    // 3 pending join requests.
    joinRequests.add(TeamJoinRequest(
      requestId: 'req_1',
      teamId: 'team_1',
      playerId: 'p6',
      message: 'I play winger, fast on the ball and happy to hold the back line too.',
      requestStatus: RequestStatus.pending,
      requestedAt: _day(-1),
    ));
    joinRequests.add(TeamJoinRequest(
      requestId: 'req_2',
      teamId: 'team_2',
      playerId: 'p1',
      message: 'Weekend striker, always up for a 5-a-side. Can bat top order.',
      requestStatus: RequestStatus.pending,
      requestedAt: _day(-2),
    ));
    joinRequests.add(TeamJoinRequest(
      requestId: 'req_3',
      teamId: 'team_2',
      playerId: 'p7',
      message: 'All-rounder, need a squad for league season.',
      requestStatus: RequestStatus.pending,
      requestedAt: _day(-3),
    ));
  }

  // Mutable RNG used by price generation during seeding.
  Random _rng = Random(0);
  Random get rand => _rng;
}
