import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:turf_arena/core/services/profile_photo.dart';
import 'package:turf_arena/data/api/adapters.dart';
import 'package:turf_arena/data/api/live_repositories.dart';
import 'package:turf_arena/data/api/sportssync_api.dart';

const _user = {
  'user_id': 'player-1',
  'full_name': 'Asha Shah',
  'email': 'asha@example.com',
  'role': 'player',
  'profile_image': 'https://example.com/asha.jpg',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('the authenticated user retains their profile image', () {
    final user = apiUser(_user);
    expect(user.profileImage, _user['profile_image']);
  });

  test('a new repository restores a session and clears it on logout', () async {
    final api = SportsSyncApi(
      baseUrl: 'http://localhost:5000/api/v1',
      client: MockClient((request) async {
        if (request.url.path.endsWith('/login')) {
          return http.Response(
            jsonEncode({'user': _user, 'token': 'saved-token'}),
            200,
          );
        }
        expect(request.headers['Authorization'], 'Bearer saved-token');
        if (request.url.path.endsWith('/logout')) {
          return http.Response('', 204);
        }
        expect(request.url.path, '/api/v1/auth/me');
        return http.Response(jsonEncode({'user': _user}), 200);
      }),
    );
    addTearDown(api.close);
    await ApiAuthRepository(api).login('asha@example.com', 'password');
    api.token = null;
    final restored = ApiAuthRepository(api);
    await restored.restoreSession();
    expect(restored.currentUser?.userId, 'player-1');
    await restored.logout();
    await ApiAuthRepository(api).restoreSession();
    expect(api.token, isNull);
  });

  test('an expired session is discarded after Flask rejects it', () async {
    const storage = FlutterSecureStorage();
    const baseUrl = 'http://localhost:5000/api/v1';
    const key = 'sportssync.session:$baseUrl';
    await storage.write(key: key, value: 'expired');
    final api = SportsSyncApi(
      baseUrl: baseUrl,
      client: MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer expired');
        return http.Response('{"error":{"message":"Expired"}}', 401);
      }),
    );
    addTearDown(api.close);
    final auth = ApiAuthRepository(api);
    await auth.restoreSession();
    expect(auth.currentUser, isNull);
    expect(api.token, isNull);
    expect(await storage.read(key: key), isNull);
  });

  test(
    'an image is encoded as a PNG and sent through the profile API',
    () async {
      final photo = await encodeProfilePhoto(
        base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNYFcoA'
        'AAKsAQB364zPAAAAAElFTkSuQmCC',
        ),
      );
      expect(UriData.parse(photo).mimeType, 'image/png');
      expect(profileImageProvider(photo), isNotNull);
      final api = SportsSyncApi(
        baseUrl: 'http://localhost:5000/api/v1',
        client: MockClient((request) async {
          expect(request.method, 'PATCH');
          expect(request.url.path, '/api/v1/auth/me');
          expect(jsonDecode(request.body), {'profile_image': photo});
          return http.Response(
            jsonEncode({
              'user': {..._user, 'profile_image': photo},
            }),
            200,
          );
        }),
      );
      addTearDown(api.close);
      final auth = ApiAuthRepository(api);
      await auth.updateProfile(profileImage: photo);
      expect(auth.currentUser?.profileImage, photo);
    },
  );
}
