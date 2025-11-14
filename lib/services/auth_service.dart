import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class AuthService {
  static const _tokenKey = 'auth_token';
  static const _lastLoginKey = 'last_login_iso';

  Future<String?> getToken() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString(_tokenKey);
  }

  Future<void> saveToken(String token) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_tokenKey, token);
  }

  Future<void> logout() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_tokenKey);
  }

  Future<void> saveLastLoginNow() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_lastLoginKey, DateTime.now().toIso8601String());
  }

  Future<DateTime?> getLastLogin() async {
    final sp = await SharedPreferences.getInstance();
    final s = sp.getString(_lastLoginKey);
    if (s == null) return null;
    try { return DateTime.parse(s); } catch (_) { return null; }
  }

  Future<Map<String, String>> getAuthHeaders() async {
    final token = await getToken();
    return {
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<(bool success, String message)> login({required String email, required String password}) async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.loginPath}');
    try {
      final res = await http.post(
        url,
        headers: {"Accept": "application/json"},
        body: {"email": email, "password": password},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final token = data['token'] ?? data['access_token'];
        if (token is String) {
          await saveToken(token);
          await saveLastLoginNow();
          return (true, 'OK');
        }
        return (false, 'Token tidak ditemukan dalam respons.');
      }
      final msg = _extractError(res.body);
      return (false, msg);
    } catch (e) {
      return (false, 'Gagal terhubung ke server: $e');
    }
  }

  Future<(bool success, String message)> register({
    required String name,
    required String email,
    required String password,
    String? passwordConfirmation,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.registerPath}');
    try {
      final res = await http.post(
        url,
        headers: {"Accept": "application/json"},
        body: {
          "name": name,
          "email": email,
          "password": password,
          if (passwordConfirmation != null) "password_confirmation": passwordConfirmation,
        },
      );
      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final token = data['token'] ?? data['access_token'];
        if (token is String) {
          await saveToken(token);
          await saveLastLoginNow();
          return (true, 'OK');
        }
        return (true, 'Registrasi berhasil');
      }
      final msg = _extractError(res.body);
      return (false, msg);
    } catch (e) {
      return (false, 'Gagal terhubung ke server: $e');
    }
  }

  Future<(bool success, Map<String, dynamic>? data, String message)> currentUser() async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.userPath}');
    try {
      final headers = await getAuthHeaders();
      final res = await http.get(url, headers: headers);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body is Map<String, dynamic>) {
          final user = body['user'] is Map<String, dynamic> ? body['user'] as Map<String, dynamic> : body;
          return (true, user, 'OK');
        }
        return (true, null, 'OK');
      }
      return (false, null, _extractError(res.body));
    } catch (e) {
      return (false, null, 'Gagal memuat user: $e');
    }
  }

  Future<(bool success, String message)> logoutRemote() async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.logoutPath}');
    try {
      final headers = await getAuthHeaders();
      final res = await http.post(url, headers: headers);
      if (res.statusCode == 200 || res.statusCode == 204) {
        await logout();
        return (true, 'OK');
      }
      return (false, _extractError(res.body));
    } catch (e) {
      return (false, 'Gagal logout: $e');
    }
  }

  Future<(bool success, Map<String, dynamic>? data, String message)> uploadAvatarBytes({
    required Uint8List bytes,
    String filename = 'avatar.jpg',
    String contentType = 'image/jpeg',
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.avatarUploadPath}');
    try {
      final token = await getToken();
      final req = http.MultipartRequest('POST', uri);
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.headers['Accept'] = 'application/json';
      req.files.add(http.MultipartFile.fromBytes('avatar', bytes, filename: filename, contentType: MediaType.parse(contentType)));
      final streamed = await req.send();
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final body = jsonDecode(res.body);
        if (body is Map<String, dynamic>) {
          return (true, body, 'OK');
        }
        return (true, null, 'OK');
      }
      return (false, null, _extractError(res.body));
    } catch (e) {
      return (false, null, 'Gagal mengunggah avatar: $e');
    }
  }

  Future<(bool success, String message)> changePassword({
    required String currentPassword,
    required String newPassword,
    String? newPasswordConfirmation,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.passwordChangePath}');
    try {
      final headers = await getAuthHeaders();
      final res = await http.post(
        url,
        headers: headers,
        body: {
          'current_password': currentPassword,
          'password': newPassword,
          if (newPasswordConfirmation != null) 'password_confirmation': newPasswordConfirmation,
        },
      );
      if (res.statusCode == 200) {
        return (true, 'OK');
      }
      return (false, _extractError(res.body));
    } catch (e) {
      return (false, 'Gagal mengubah password: $e');
    }
  }

  String _extractError(String body) {
    try {
      final m = jsonDecode(body) as Map<String, dynamic>;
      return m['message']?.toString() ?? 'Terjadi kesalahan';
    } catch (_) {
      return 'Terjadi kesalahan';
    }
  }
}
