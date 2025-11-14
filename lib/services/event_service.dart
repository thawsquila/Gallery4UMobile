import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; // untuk debugPrint
import '../config/api_config.dart';
import 'auth_service.dart';

class EventItem {
  final int id;
  final String title;
  final String? description;
  final String? imageUrl;
  final String? date;
  final String? location;
  final String? time;
  final String? ticket;
  final int? capacity;

  EventItem({
    required this.id,
    required this.title,
    this.description,
    this.imageUrl,
    this.date,
    this.location,
    this.time,
    this.ticket,
    this.capacity,
  });

  factory EventItem.fromJson(Map<String, dynamic> json) {
    String? img = (json['image_url'] ?? json['thumbnail'] ?? json['gambar'])?.toString();
    // Map storage path to public images for events or posts
    if (img != null && img.isNotEmpty) {
      // Normalize common storage prefixes -> public images
      if (img.contains('/storage/events/')) {
        img = img.replaceFirst('/storage/events/', '/images/events/');
      } else if (img.contains('public/storage/events/')) {
        img = img.replaceFirst('public/storage/events/', 'images/events/');
      } else if (img.contains('/storage/posts/')) {
        img = img.replaceFirst('/storage/posts/', '/images/posts/');
      } else if (img.contains('public/storage/posts/')) {
        img = img.replaceFirst('public/storage/posts/', 'images/posts/');
      } else if (img.startsWith('events/')) {
        img = 'images/$img';
      } else if (img.startsWith('posts/')) {
        img = 'images/$img';
      }
      // If only a filename is provided, default to posts folder (shared with news)
      final isFilenameOnly = !img.contains('/') && img.contains('.');
      if (isFilenameOnly) {
        img = 'images/posts/$img';
      }
    }
    if (img != null && img.isNotEmpty && !img.startsWith('http')) {
      if (img.startsWith('/')) {
        img = '${ApiConfig.baseUrl}$img';
      } else {
        img = '${ApiConfig.baseUrl}/$img';
      }
    }
    
    debugPrint('[EVENT] IMG URL => $img');
    
    // Description: accept several common keys and strip basic HTML
    String? desc = (json['description'] ?? json['deskripsi'] ?? json['summary'] ?? json['excerpt'] ?? json['content'] ?? json['isi'])?.toString();
    if (desc != null && desc.isNotEmpty) {
      desc = desc.replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    }

    // Time: accept several common keys, including waktu_mulai
    String? time = (json['time'] ?? json['waktu_mulai'] ?? json['waktu'] ?? json['jam'] ?? json['start_time'] ?? json['pukul'])?.toString();

    int? parseInt(dynamic v) { if (v == null) return null; if (v is int) return v; return int.tryParse('$v'); }
    return EventItem(
      id: (json["id"] ?? 0) is int ? json["id"] as int : int.tryParse('${json["id"]}') ?? 0,
      title: (json['title'] ?? json['judul'] ?? '').toString(),
      description: desc,
      imageUrl: img,
      date: (json['date'] ?? json['tanggal'])?.toString(),
      location: (json['location'] ?? json['lokasi'])?.toString(),
      time: time,
      ticket: (json['ticket'] ?? json['tiket'] ?? json['price_label'] ?? json['harga_label'])?.toString(),
      capacity: parseInt(json['capacity'] ?? json['kapasitas'] ?? json['quota'] ?? json['kuota']),
    );
  }
}

class EventService {
  final _auth = AuthService();
  Future<List<EventItem>> getUpcomingEvents() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.eventsUpcomingPath}');
    final res = await http.get(uri, headers: {"Accept": "application/json"});
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat upcoming event (${res.statusCode})');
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
    return data.whereType<Map<String, dynamic>>().map((e) => EventItem.fromJson(e)).toList();
  }

  Future<List<EventItem>> getEvents() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.eventsPath}');
    final res = await http.get(uri, headers: {"Accept": "application/json"});
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat event (${res.statusCode})');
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
    return data.whereType<Map<String, dynamic>>().map((e) => EventItem.fromJson(e)).toList();
  }

  Future<EventItem> getEventDetail(int id) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.eventDetailPath}/$id');
    final res = await http.get(uri, headers: {"Accept": "application/json"});
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat detail event (${res.statusCode})');
    }
    final body = jsonDecode(res.body);
    if (body is Map<String, dynamic> && body['data'] is Map<String, dynamic>) {
      return EventItem.fromJson(body['data'] as Map<String, dynamic>);
    }
    return EventItem.fromJson(body as Map<String, dynamic>);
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
    throw Exception('Gagal increment views event (${res.statusCode})');
  }

  Future<List<Map<String, dynamic>>> getComments(int id) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementPostsPrefix}/$id/comments');
    final res = await http.get(uri, headers: {"Accept": "application/json"});
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat komentar event (${res.statusCode})');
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
    final res = await http.post(
      uri,
      headers: {...headers, 'Content-Type': 'application/json'},
      body: jsonEncode({'content': content}),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      try {
        final body = jsonDecode(res.body);
        if (body is Map && body['data'] is Map<String, dynamic>) return (true, body['data'] as Map<String, dynamic>);
        return (true, null);
      } catch (_) {
        return (true, null);
      }
    }
    return (false, null);
  }

  Future<bool> deleteComment({required int postId, required int commentId}) async {
    final headers = await _auth.getAuthHeaders();
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementPostsPrefix}/$postId/comments/$commentId');
    debugPrint('[EVENT] deleteComment: $uri');
    final res = await http.delete(
      uri,
      headers: {...headers, 'Accept': 'application/json'},
    );
    debugPrint('[EVENT] deleteComment response: ${res.statusCode}');
    return res.statusCode >= 200 && res.statusCode < 300;
  }
}
