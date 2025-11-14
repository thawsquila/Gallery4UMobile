import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; // untuk debugPrint
import '../config/api_config.dart';
import 'auth_service.dart';

class NewsItem {
  final int id;
  final String title;
  final String? summary;
  final String? imageUrl;
  final String? date;

  NewsItem({
    required this.id,
    required this.title,
    this.summary,
    this.imageUrl,
    this.date,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? 0) is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0;
    final title = (json['title'] ?? json['judul'] ?? '').toString();
    String? summary = (json['summary'] ?? json['excerpt'] ?? json['ringkasan'] ?? json['deskripsi'] ?? json['content'] ?? json['isi'])?.toString();
    if (summary != null && summary.isNotEmpty) {
      // strip simple HTML tags and collapse whitespace
      summary = summary
          .replaceAll(RegExp(r'<[^>]+>'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }
    String? img = (json['image_url']
            ?? json['gambar_url']
            ?? json['file_url']
            ?? json['thumbnail']
            ?? json['thumbnail_url']
            ?? json['image']
            ?? json['cover']
            ?? json['foto']
            ?? json['gambar'])
        ?.toString();
    // Fallback: nested array like images/fotos
    if ((img == null || img.isEmpty || img == 'null')) {
      // common nested arrays
      final lists = [json['images'], json['fotos'], json['media']];
      for (final l in lists) {
        if (l is List && l.isNotEmpty) {
          final first = l.first;
          if (first is Map<String, dynamic>) {
            img = (first['url']
                    ?? first['image_url']
                    ?? first['file_url']
                    ?? first['thumbnail']
                    ?? first['path']
                    ?? first['gambar'])
                ?.toString();
            if (img != null && img.isNotEmpty) break;
          } else if (first is String) {
            img = first;
            break;
          }
        }
      }
    }
    // Map common Laravel paths to public images
    if (img != null && img.isNotEmpty) {
      // storage -> images mapping for posts
      if (img.contains('/storage/posts/')) {
        img = img.replaceFirst('/storage/posts/', '/images/posts/');
      }
      // if only filename, assume images/posts/<file>
      final isFilenameOnly = !img.contains('/') && img.contains('.');
      if (isFilenameOnly) {
        img = 'images/posts/$img';
      }
    }
    // Normalize to absolute URL only
    if (img != null && img.isNotEmpty && !img.startsWith('http')) {
      if (img.startsWith('/')) {
        img = '${ApiConfig.baseUrl}$img';
      } else {
        img = '${ApiConfig.baseUrl}/$img';
      }
    }
    
    debugPrint('[NEWS] IMG URL => $img');
    
    final date = (json['date'] ?? json['published_at'] ?? json['tanggal'] ?? json['created_at'] ?? json['updated_at'])?.toString();
    return NewsItem(
      id: id,
      title: title,
      summary: summary,
      imageUrl: img,
      date: date,
    );
  }
}

class NewsService {
  final _auth = AuthService();
  Future<String> fetchLatestTitle() async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.newsLatestPath}');
    final res = await http.get(url, headers: {"Accept": "application/json"});
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat berita (${res.statusCode})');
    }
    final body = jsonDecode(res.body);
    // Defensive parsing for common Laravel API shapes
    if (body is Map<String, dynamic>) {
      if (body['title'] is String) return body['title'] as String;
      if (body['data'] is Map && (body['data']['title'] is String)) {
        return body['data']['title'] as String;
      }
      if (body['data'] is List && (body['data'] as List).isNotEmpty) {
        final first = (body['data'] as List).first;
        if (first is Map && first['title'] is String) return first['title'] as String;
      }
    }
    return 'Judul Berita';
  }

  Future<List<NewsItem>> getNews() async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.newsLatestPath}');
    final res = await http.get(url, headers: {"Accept": "application/json"});
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat daftar berita (${res.statusCode})');
    }
    final body = jsonDecode(res.body);
    List data;
    if (body is Map<String, dynamic> && body['data'] is List) {
      data = body['data'] as List;
    } else if (body is List) {
      data = body;
    } else {
      data = [];
    }
    return data.whereType<Map<String, dynamic>>().map((e) => NewsItem.fromJson(e)).toList();
  }

  Future<NewsItem> getNewsDetail(int id) async {
    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.newsLatestPath}/$id');
    final res = await http.get(url, headers: {"Accept": "application/json"});
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat detail berita (${res.statusCode})');
    }
    final body = jsonDecode(res.body);
    if (body is Map<String, dynamic> && body['data'] is Map<String, dynamic>) {
      return NewsItem.fromJson(body['data'] as Map<String, dynamic>);
    }
    return NewsItem.fromJson(body as Map<String, dynamic>);
  }

  Future<int> incrementViews(int id) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementPostsPrefix}/$id/view');
    final res = await http.post(uri, headers: {"Accept": "application/json"});
    if (res.statusCode >= 200 && res.statusCode < 300) {
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['views'] != null) return int.tryParse('${body['views']}') ?? 0;
      } catch (_) {}
      return 0;
    }
    throw Exception('Gagal increment views (${res.statusCode})');
  }

  Future<List<Map<String, dynamic>>> getComments(int id) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementPostsPrefix}/$id/comments');
    final res = await http.get(uri, headers: {"Accept": "application/json"});
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat komentar (${res.statusCode})');
    }
    final body = jsonDecode(res.body);
    List list;
    if (body is Map && body['data'] is List) {
      list = body['data'];
    } else if (body is List) {
      list = body;
    } else {
      list = [];
    }
    return list.whereType<Map<String, dynamic>>().toList();
  }

  Future<(bool success, Map<String, dynamic>? comment)> addComment({required int id, required String content}) async {
    final headers = await _auth.getAuthHeaders();
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementPostsPrefix}/$id/comments');
    final res = await http.post(uri, headers: {...headers, 'Content-Type': 'application/json'}, body: jsonEncode({
      'content': content,
    }));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['data'] is Map<String, dynamic>) return (true, body['data'] as Map<String, dynamic>);
        return (true, null);
      } catch (_) {
        return (true, null);
      }
    }
    final msg = 'Gagal menambah komentar (${res.statusCode})';
    debugPrint(msg);
    return (false, null);
  }

  Future<bool> deleteComment({required int postId, required int commentId}) async {
    final headers = await _auth.getAuthHeaders();
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementPostsPrefix}/$postId/comments/$commentId');
    debugPrint('[NEWS] deleteComment: $uri');
    final res = await http.delete(
      uri,
      headers: {...headers, 'Accept': 'application/json'},
    );
    debugPrint('[NEWS] deleteComment response: ${res.statusCode}');
    return res.statusCode >= 200 && res.statusCode < 300;
  }
}
