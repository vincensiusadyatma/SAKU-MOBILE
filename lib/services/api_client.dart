import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'auth_service.dart';

/// Panggil API web dengan token login. 401 jadi [UnauthorizedException], kode 4xx/5xx lain jadi [ApiException]
/// berisi pesan `error` dari server.
Future<Map<String, dynamic>> apiRequest(
  String method,
  String path, {
  Map<String, String>? query,
  Map<String, dynamic>? body,
}) async {
  final session = AuthService.current;
  if (session == null || !DateTime.now().isBefore(session.expiresAt)) throw const UnauthorizedException();

  final uri = Uri.parse('$apiBaseUrl$path').replace(queryParameters: query != null && query.isNotEmpty ? query : null);
  final request = http.Request(method, uri)..headers['Authorization'] = 'Bearer ${session.accessToken}';
  if (body != null) {
    request.headers['Content-Type'] = 'application/json';
    request.body = jsonEncode(body);
  }
  final res = await (() async => http.Response.fromStream(await apiHttp.send(request)))().timeout(apiTimeout);

  Map<String, dynamic> json = {};
  try {
    json = jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {}

  if (res.statusCode == 401) throw const UnauthorizedException();
  if (res.statusCode >= 400) {
    throw ApiException(json['error'] as String? ?? 'Permintaan gagal (${res.statusCode}).');
  }
  return json;
}
