import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Token tidak ada, salah, atau sudah kedaluwarsa. Layar harus kembali ke login.
class UnauthorizedException implements Exception {
  const UnauthorizedException();

  @override
  String toString() => 'Sesi berakhir. Silakan masuk lagi.';
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.expiresAt,
    required this.userId,
    required this.username,
  });

  final String accessToken;
  final DateTime expiresAt;
  final int userId;
  final String username;
}

class LoginResult {
  const LoginResult({this.session, this.error});

  final AuthSession? session;
  final String? error;

  bool get ok => session != null;
}

/// Satu client dipakai ulang agar koneksi (dan TLS handshake) tidak dibuat tiap request.
final apiHttp = http.Client();

const apiTimeout = Duration(seconds: 20);

class AuthService {
  // Sesi aktif. Dikirim sebagai Bearer token ke API web.
  static AuthSession? current;

  /// Hapus sesi di app, lalu cabut token di server. Gagal kirim ke server tidak menghalangi keluar.
  static Future<void> signOut() async {
    final session = current;
    current = null;
    if (session == null) return;
    try {
      await apiHttp
          .post(
            Uri.parse('$apiBaseUrl/api/mobile/logout'),
            headers: {'Authorization': 'Bearer ${session.accessToken}'},
          )
          .timeout(apiTimeout);
    } catch (_) {}
  }

  Uri _uri(String path) => Uri.parse('$apiBaseUrl$path');

  Future<LoginResult> login({required String username, required String password}) async {
    final res = await apiHttp
        .post(
          _uri('/api/mobile/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(apiTimeout);
    final body = jsonDecode(res.body) as Map<String, dynamic>;

    if (res.statusCode == 200) {
      final user = body['user'] as Map<String, dynamic>;
      current = AuthSession(
        accessToken: body['accessToken'] as String,
        expiresAt: DateTime.fromMillisecondsSinceEpoch((body['expiresAt'] as int) * 1000),
        userId: user['id'] as int,
        username: user['username'] as String,
      );
      return LoginResult(session: current);
    }
    return LoginResult(error: body['error'] as String?);
  }
}
