import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../data/models/player.dart';
import '../../data/models/user.dart';
import '../../data/api/sportssync_api.dart';
import '../../data/providers.dart';
import '../../data/repositories/auth_repository.dart';

/// Holds the signed-in user and notifies the router + widgets on change.
class AuthController extends ChangeNotifier {
  AuthController({required AuthRepository auth}) : _auth = auth;

  final AuthRepository _auth;

  User? get user => _auth.currentUser;
  bool get isLoggedIn => _auth.isLoggedIn;
  UserRole get role => _auth.currentUser?.role ?? UserRole.player;
  Player? get player => _auth.currentPlayer;

  /// Landing path for the current role.
  String get homePath => role == UserRole.admin ? '/admin' : '/home';

  /// Returns an error message, or null on success.
  Future<String?> login(String email, String password) async {
    try {
      await _auth.login(email, password);
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Try again.';
    }
  }

  /// Returns an error message, or null on success.
  Future<String?> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? preferredSport,
    SkillLevel skillLevel = SkillLevel.intermediate,
    String city = '',
  }) async {
    try {
      await _auth.register(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
        role: role,
        preferredSport: preferredSport,
        skillLevel: skillLevel,
        city: city,
      );
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      return e.message;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Try again.';
    }
  }

  Future<void> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? city,
    String? preferredSport,
    SkillLevel? skillLevel,
    String? bio,
    String? profileImage,
  }) async {
    await _auth.updateProfile(
      fullName: fullName,
      phoneNumber: phoneNumber,
      city: city,
      preferredSport: preferredSport,
      skillLevel: skillLevel,
      bio: bio,
      profileImage: profileImage,
    );
    notifyListeners();
  }

  Future<void> logout() async {
    await _auth.logout();
    notifyListeners();
  }
}

final authControllerProvider = ChangeNotifierProvider<AuthController>((ref) {
  return AuthController(auth: ref.watch(authRepositoryProvider));
});
