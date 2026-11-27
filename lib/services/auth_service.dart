import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constant.dart';
import 'token_store.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();
  final http.Client _client = http.Client();

  Uri _uri(String path) {
    final base = Uri.parse(ApiConstant.baseUrlLaravel);
    return base.replace(
      path: '${base.path.replaceFirst(RegExp(r'/$'), '')}/$path',
    );
  }

  Map<String, dynamic> _decode(http.Response response) {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Respons server tidak valid (${response.statusCode}).');
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Format respons server tidak sesuai.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errors = decoded['errors'];
      if (errors is Map && errors.values.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) {
          throw Exception(first.first.toString());
        }
      }
      throw Exception(
        (decoded['message'] ?? 'Permintaan gagal.').toString(),
      );
    }

    return decoded;
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final response = await _client
        .post(
          _uri(ApiConstant.registerPath),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'name': name.trim(),
            'email': email.trim().toLowerCase(),
            'password': password,
            'password_confirmation': passwordConfirmation,
          }),
        )
        .timeout(const Duration(seconds: 25));

    final data = _decode(response);
    final token = data['token']?.toString();
    if (token == null || token.isEmpty) {
      throw Exception('Token tidak diterima dari server.');
    }
    await TokenStore.saveToken(token);
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final response = await _client
        .post(
          _uri(ApiConstant.loginPath),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'email': email.trim().toLowerCase(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 25));

    final data = _decode(response);
    final token = data['token']?.toString();
    if (token == null || token.isEmpty) {
      throw Exception('Token tidak diterima dari server.');
    }
    await TokenStore.saveToken(token);
  }

  Future<Map<String, dynamic>> me() async {
    final token = await TokenStore.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Belum login.');
    }

    final response = await _client
        .get(
          _uri(ApiConstant.userPath),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 20));

    final data = _decode(response);
    final user = data['user'];
    if (user is! Map) throw Exception('Data akun tidak ditemukan.');
    return Map<String, dynamic>.from(user);
  }

  Future<void> logout() async {
    final token = await TokenStore.getToken();
    try {
      if (token != null && token.isNotEmpty) {
        await _client
            .post(
              _uri(ApiConstant.logoutPath),
              headers: {
                'Accept': 'application/json',
                'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 12));
      }
    } catch (_) {
      // Token tetap dihapus secara lokal meskipun server sedang offline.
    } finally {
      await TokenStore.clearToken();
    }
  }

  Future<bool> hasValidSession() async {
    final token = await TokenStore.getToken();
    if (token == null || token.isEmpty) return false;

    try {
      await me();
      return true;
    } catch (_) {
      await TokenStore.clearToken();
      return false;
    }
  }
}
