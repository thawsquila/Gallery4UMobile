import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class TeacherItem {
  final int id;
  final String name;
  final String subject;
  final String photoUrl;
  final String email;

  TeacherItem({
    required this.id,
    required this.name,
    required this.subject,
    required this.photoUrl,
    required this.email,
  });

  factory TeacherItem.fromMap(Map<String, dynamic> m) {
    int toInt(dynamic v) {
      if (v is int) return v;
      return int.tryParse('$v') ?? 0;
    }
    String s(dynamic v) => (v ?? '').toString();

    String normalizePhoto(String raw) {
      final v = s(raw).trim();
      if (v.isEmpty) return '';
      if (v.startsWith('http://') || v.startsWith('https://')) return v;
      final path = v.startsWith('/') ? v : '/$v';
      return '${ApiConfig.baseUrl}$path';
    }

    return TeacherItem(
      id: toInt(m['id']),
      name: s(m['name'] ?? m['nama'] ?? m['full_name']),
      subject: s(m['subject'] ?? m['mapel'] ?? m['position'] ?? ''),
      photoUrl: normalizePhoto(m['photo_url'] ?? m['photo'] ?? m['avatar_url'] ?? m['avatar'] ?? ''),
      email: s(m['email']),
    );
  }
}

class TeacherService {
  Future<List<TeacherItem>> getTeachers({String query = ''}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.teachersPath}')
        .replace(queryParameters: query.trim().isEmpty ? null : {'q': query.trim()});
    try {
      final res = await http.get(uri, headers: {"Accept": "application/json"});
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final body = jsonDecode(res.body);
        final List list = (body is Map && body['data'] is List)
            ? (body['data'] as List)
            : (body is List ? body : const []);
        return list.map((e) => TeacherItem.fromMap(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return const <TeacherItem>[];
  }
}
