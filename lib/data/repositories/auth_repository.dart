import '../models/player.dart';
import '../models/user.dart';
import '../mock/mock_data.dart';

/// Thrown when credentials are wrong or the account is suspended.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// In-memory authentication backed by [MockDataStore].
///
/// Swap for a real API client later: the only public surface is
/// [login], [register], [logout] and [currentUser].
class AuthRepository {
  AuthRepository({MockDataStore? store}) : _store = store ?? MockDataStore.instance;

  final MockDataStore _store;

  User? _currentUser;

  /// The logged-in user, or null when signed out.
  User? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;

  /// The player specialization of the current user (null for admins).
  Player? get currentPlayer {
    final u = _currentUser;
    if (u == null) return null;
    return _store.playerForUser(u.userId);
  }

  Future<User> login(String email, String password) async {
    await _delay();
    if (_store.simulateError) {
      throw AuthException('Could not reach the server. Try again.');
    }

    final user = _store.findUserByEmail(email.trim());
    if (user == null || user.passwordHash != password) {
      throw const AuthException('Incorrect email or password');
    }
    if (user.accountStatus == UserStatus.suspended) {
      throw const AuthException('This account is suspended. Contact support.');
    }

    _currentUser = user;
    return user;
  }

  /// Registers a new user. Returns the created user.
  ///
  /// Mock behaviour: succeeds if the email is unique, then the caller is
  /// expected to [login] (the UI prefills the email on the login screen).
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
    await _delay();
    if (_store.simulateError) {
      throw AuthException('Could not reach the server. Try again.');
    }
    if (_store.findUserByEmail(email) != null) {
      throw AuthException('An account with this email already exists');
    }

    final userId = 'u_${email.hashCode.abs().toRadixString(36)}';
    final user = User(
      userId: userId,
      fullName: fullName.trim(),
      email: email.trim(),
      phoneNumber: phone.trim(),
      passwordHash: password,
      role: role,
      registrationDate: DateTime.now(),
      accountStatus: UserStatus.active,
    );
    _store.users[userId] = user;

    if (role == UserRole.player) {
      _store.players['p_${userId.hashCode.abs().toRadixString(36)}'] = Player(
        playerId: 'p_${userId.hashCode.abs().toRadixString(36)}',
        userId: userId,
        preferredSport: preferredSport,
        skillLevel: skillLevel,
        city: city,
        bio: '',
      );
    }

    return user;
  }

  void logout() {
    _currentUser = null;
  }

  /// Updates the signed-in user's profile (name, phone, city, preferred
  /// sport, skill level, bio).
  Future<void> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? city,
    String? preferredSport,
    SkillLevel? skillLevel,
    String? bio,
  }) async {
    await _delay();
    if (_store.simulateError) {
      throw const AuthException('Could not save changes. Try again.');
    }
    final user = _currentUser;
    if (user == null) throw const AuthException('Not signed in');

    _store.users[user.userId] = User(
      userId: user.userId,
      fullName: fullName?.trim().isEmpty == true ? user.fullName : fullName!.trim(),
      email: user.email,
      phoneNumber: phoneNumber?.trim() ?? user.phoneNumber,
      passwordHash: user.passwordHash,
      role: user.role,
      registrationDate: user.registrationDate,
      accountStatus: user.accountStatus,
    );

    final player = _store.playerForUser(user.userId);
    if (player != null) {
      _store.players[player.playerId] = Player(
        playerId: player.playerId,
        userId: player.userId,
        preferredSport: preferredSport ?? player.preferredSport,
        skillLevel: skillLevel ?? player.skillLevel,
        city: city ?? player.city,
        bio: bio ?? player.bio,
      );
    }
    _currentUser = _store.users[user.userId];
  }

  Future<void> _delay() async {
    await Future<void>.delayed(const Duration(milliseconds: 550));
  }
}
