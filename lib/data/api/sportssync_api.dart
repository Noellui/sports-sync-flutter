import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

/// Shared Flask API transport.
class SportsSyncApi {
  SportsSyncApi({
    required String baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : baseUrl = baseUrl.replaceFirst(RegExp(r'/$'), ''),
       _client = client ?? http.Client();

  static const configuredUrl = String.fromEnvironment(
    'SPORTSSYNC_API_URL',
    defaultValue: kIsWeb ? '/api/v1' : '',
  );
  final String baseUrl;
  final http.Client _client;
  final Duration timeout;
  String? token;

  Future<Map<String, dynamic>> get(String path) => _send('GET', path);
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      _send('POST', path, body);
  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) =>
      _send('PATCH', path, body);
  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    request.headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    late http.Response response;
    try {
      response = await (() async => http.Response.fromStream(
        await _client.send(request),
      ))().timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        0,
        'SportsSync timed out. Check your connection and try again.',
      );
    } catch (_) {
      throw const ApiException(
        0,
        'Could not reach SportsSync. Check the API address and connection.',
      );
    }
    if (response.statusCode == 204) return const {};
    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw ApiException(
        response.statusCode,
        'Invalid response from SportsSync',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw ApiException(
        response.statusCode,
        'Invalid response from SportsSync',
      );
    }
    if (response.statusCode >= 400) {
      final error = decoded['error'];
      final message = error is Map ? error['message'] : null;
      throw ApiException(
        response.statusCode,
        message is String ? message : 'Request failed (${response.statusCode})',
      );
    }
    return decoded;
  }

  void close() => _client.close();
}
