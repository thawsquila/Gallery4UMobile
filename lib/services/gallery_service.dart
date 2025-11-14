import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';
import 'package:flutter/foundation.dart'; // untuk debugPrint

class GalleryItem {
  final int id;
  final String title;
  final String description;
  final String imageUrl;
  final String date;
  final String category;
  final List<String> photos;
  final int views;
  final int likes;
  final int comments;
  final bool liked;

  GalleryItem({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.date,
    required this.category,
    this.photos = const [],
    this.views = 0,
    this.likes = 0,
    this.comments = 0,
    this.liked = false,
  });

  factory GalleryItem.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? 0) is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0;
    final title = (json['title'] ?? json['judul'] ?? '').toString();
    final desc = (json['description'] ?? json['deskripsi'] ?? '').toString();
    String img = (json['image_url'] ?? json['gambar_url'] ?? json['file_url'] ?? json['gambar'])?.toString() ?? '';
    // Fallback: if image is nested in fotos array
    if ((img.isEmpty || img == 'null') && json['fotos'] is List && (json['fotos'] as List).isNotEmpty) {
      final first = (json['fotos'] as List).first;
      if (first is Map<String, dynamic>) {
        img = (first['file_url'] ?? first['gambar_url'] ?? first['image_url'] ?? first['file'])?.toString() ?? '';
        // If only filename provided (e.g., "abc.jpg"), assume public/images/gallery/<file>
        if (img.isNotEmpty && !img.startsWith('http') && !img.startsWith('/')) {
          img = 'images/gallery/$img';
        }
      }
    }
    if (img.isNotEmpty && !img.startsWith('http')) {
      if (img.startsWith('/')) {
        img = '${ApiConfig.baseUrl}$img';
      } else {
        img = '${ApiConfig.baseUrl}/$img';
      }
    }
    
    debugPrint('IMG URL => $img');
    
    final date = (json['date'] ?? json['tanggal'] ?? json['created_at'] ?? '').toString();
    final category = (json['category'] ?? json['kategori'] ?? json['kategori_nama'] ?? '').toString();

    // Collect photos for detail/masonry (support many possible API shapes)
    final List<String> photos = [];
    List candidates = [];
    // Common list keys
    if (json['fotos'] is List) {
      candidates = json['fotos'];
    } else if (json['images'] is List) {
      candidates = json['images'];
    } else if (json['media'] is List) {
      candidates = json['media'];
    } else if (json['photos'] is List) {
      candidates = json['photos'];
    } else if (json['detail_photos'] is List) {
      candidates = json['detail_photos'];
    } else if (json['gallery_photos'] is List) {
      candidates = json['gallery_photos'];
    } else if (json['koleksi'] is List) {
      candidates = json['koleksi'];
    }
    // Some APIs may send a single string or comma-separated string
    if (candidates.isEmpty) {
      final dynamic singlePhotos = json['photos'] ?? json['foto'] ?? json['gambar_lain'] ?? json['gallery'];
      if (singlePhotos is String && singlePhotos.trim().isNotEmpty) {
        candidates = singlePhotos.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      } else if (singlePhotos is Map<String, dynamic> && singlePhotos['items'] is List) {
        candidates = singlePhotos['items'];
      }
    }
    for (final it in candidates) {
      String? p;
      if (it is Map<String, dynamic>) {
        p = (it['url'] ?? it['file_url'] ?? it['gambar_url'] ?? it['image_url'] ?? it['thumbnail'] ?? it['path'] ?? it['file'])?.toString();
      } else if (it is String) {
        p = it;
      }
      if (p != null && p.isNotEmpty) {
        if (!p.startsWith('http')) {
          if (p.startsWith('/')) {
            p = '${ApiConfig.baseUrl}$p';
          } else {
            // Heuristic: if only filename provided, assume in images/gallery
            final looksLikeFilename = p.contains('.') && !p.contains('/') && !p.contains(' ');
            p = looksLikeFilename ? '${ApiConfig.baseUrl}/images/gallery/$p' : '${ApiConfig.baseUrl}/$p';
          }
        }
        photos.add(p);
      }
    }
    // Counts (defensive across possible key names)
    int parseInt(dynamic v) {
      if (v == null) return 0; if (v is int) return v; return int.tryParse('$v') ?? 0;
    }
    final views = parseInt(
      json['views'] ?? json['view_count'] ?? json['views_count'] ?? json['total_views'] ?? json['jumlah_view'] ?? json['total_view']
    );
    int likes = parseInt(
      json['likes'] ?? json['like_count'] ?? json['likes_count'] ?? json['total_likes'] ?? json['jumlah_like'] ?? json['suka'] ?? json['total_suka']
    );
    int comments = parseInt(
      json['comments'] ?? json['comment_count'] ?? json['comments_count'] ?? json['total_comments'] ?? json['jumlah_komentar'] ?? json['komentar'] ?? json['total_komentar']
    );
    // If API sends arrays for likes/comments, derive their lengths
    try {
      if (likes == 0) {
        final dynamic likesField = json['likes'] ?? json['suka'];
        if (likesField is List) likes = likesField.length;
      }
      if (comments == 0) {
        final dynamic commentsField = json['comments'] ?? json['komentar'];
        if (commentsField is List) comments = commentsField.length;
      }
    } catch (_) {}

    // liked status (various keys)
    final liked = (
      json['liked'] == true ||
      json['is_liked'] == true ||
      json['user_liked'] == true ||
      json['like_status'] == true ||
      '${json['status']}' == 'liked'
    );

    return GalleryItem(
      id: id,
      title: title,
      description: desc,
      imageUrl: img,
      date: date,
      category: category,
      photos: photos,
      views: views,
      likes: likes,
      comments: comments,
      liked: liked,
    );
  }

}

class GalleryService {
  final _auth = AuthService();
  Future<List<GalleryItem>> getGalleryItems() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.galleryPath}'),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        debugPrint('Response body: ${response.body}');
        final dynamic responseData = json.decode(response.body);
        List<dynamic> data;
        
        if (responseData is Map<String, dynamic> && responseData.containsKey('data')) {
          data = responseData['data'];
        } else if (responseData is List) {
          data = responseData;
        } else {
          throw Exception('Unexpected response format');
        }
        
        return data.map((item) => GalleryItem.fromJson(item)).toList();
      } else {
        debugPrint('Error status code: ${response.statusCode}');
        debugPrint('Error response: ${response.body}');
        throw Exception('Failed to load gallery items: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Exception caught: $e');
      throw Exception('Failed to load gallery items: $e');
    }
  }

  Future<GalleryItem> getGalleryDetail(int id) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.galleryDetailPath}/$id'),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final dynamic data = json.decode(response.body);
        if (data is Map<String, dynamic> && data.containsKey('data')) {
          return GalleryItem.fromJson(data['data']);
        }
        return GalleryItem.fromJson(data);
      } else {
        debugPrint('Error status code: ${response.statusCode}');
        debugPrint('Error response: ${response.body}');
        throw Exception('Failed to load gallery detail: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Exception caught: $e');
      throw Exception('Failed to load gallery detail: $e');
    }
  }

  Future<int> incrementViews(int id) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/$id/view');
    final res = await http.post(uri, headers: {"Accept": "application/json"});
    if (res.statusCode >= 200 && res.statusCode < 300) {
      try {
        final body = json.decode(res.body);
        if (body is Map && body['views'] != null) return int.tryParse('${body['views']}') ?? 0;
      } catch (_) {}
      return 0;
    }
    throw Exception('Gagal increment views galeri (${res.statusCode})');
  }

  Future<(bool liked, int likes)> toggleLike(int id) async {
    final headers = await _auth.getAuthHeaders();
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/$id/like');
    debugPrint('[GALLERY] toggleLike request to: $uri');
    final res = await http.post(
      uri,
      headers: {
        'Accept': 'application/json',
        ...headers,
      },
    );
    debugPrint('[GALLERY] toggleLike response status: ${res.statusCode}');
    debugPrint('[GALLERY] toggleLike response body: ${res.body}');
    if (res.statusCode >= 200 && res.statusCode < 300) {
      try {
        final body = json.decode(res.body);
        Map<String, dynamic> root = {};
        if (body is Map<String, dynamic>) {
          root = body;
        }
        final Map<String, dynamic> data = (root['data'] is Map<String, dynamic>) ? root['data'] as Map<String, dynamic> : root;
        bool liked = false;
        // Determine liked state from various hints
        if (data.containsKey('liked')) {
          liked = data['liked'] == true;
        } else if (data.containsKey('status')) {
          liked = '${data['status']}'.toLowerCase().contains('liked');
        } else if (root.containsKey('message')) {
          final msg = '${root['message']}'.toLowerCase();
          if (msg.contains('unlike') || msg.contains('unliked')) {
            liked = false;
          } else if (msg.contains('like')) {
            liked = true;
          }
        }
        int likeCount = 0;
        final dynamic likeRaw = data['likes'] ?? data['like_count'] ?? root['likes'] ?? root['like_count'];
        if (likeRaw is int) {
          likeCount = likeRaw;
        } else {
          likeCount = int.tryParse('$likeRaw') ?? 0;
        }
        debugPrint('[GALLERY] toggleLike parsed: liked=$liked, likes=$likeCount');
        return (liked, likeCount);
      } catch (e) {
        debugPrint('[GALLERY] toggleLike parse error: $e');
        // Fallback: optimistic toggle without count
        return (true, 0);
      }
    }
    debugPrint('[GALLERY] toggleLike failed with status ${res.statusCode}');
    throw Exception('Gagal menyukai galeri (${res.statusCode})');
  }

  Future<List<Map<String, dynamic>>> getComments(int id) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/$id/comments');
    final res = await http.get(uri, headers: {"Accept": "application/json"});
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat komentar galeri (${res.statusCode})');
    }
    final body = json.decode(res.body);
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

  Future<(bool success, Map<String, dynamic>? comment)> addComment({required int id, required String content, int? parentId}) async {
    final headers = await _auth.getAuthHeaders();
    final uri = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/$id/comments');
    final res = await http.post(
      uri,
      headers: {...headers, 'Content-Type': 'application/json'},
      body: json.encode({
        'content': content,
        if (parentId != null) 'parent_id': parentId,
        if (parentId != null) 'parentId': parentId,
      }),
    );
    if (res.statusCode >= 200 && res.statusCode < 300) {
      try {
        final body = json.decode(res.body);
        if (body is Map && body['data'] is Map<String, dynamic>) return (true, body['data'] as Map<String, dynamic>);
        return (true, null);
      } catch (_) {
        return (true, null);
      }
    }
    return (false, null);
  }

  Future<(bool success, int status, String message)> deleteComment({required int galleryId, required int commentId}) async {
    final headers = await _auth.getAuthHeaders();
    final baseEngagement = ApiConfig.engagementGalleriesPrefix.split('/galleries').first; // '/api/engagement'

    // List of (method, uri, body) attempts
    final attempts = <(String method, Uri uri, Map<String, String>? body)>[
      // DELETE variants
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/$galleryId/comments/$commentId'), null),
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/comments/$commentId'), null),
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}$baseEngagement/comments/$commentId'), null),
      // Sometimes public layer
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}/api/public/galleries/$galleryId/comments/$commentId'), null),
      // "comment" singular variants
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/$galleryId/comment/$commentId'), null),
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}$baseEngagement/comment/$commentId'), null),
      // DELETE with /delete suffix
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/comments/$commentId/delete'), null),
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}$baseEngagement/comments/$commentId/delete'), null),
      // Generic comments collection (non-engagement)
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}/api/comments/$commentId'), null),
      ('DELETE', Uri.parse('${ApiConfig.baseUrl}/api/public/comments/$commentId'), null),
      // Method override POST variants
      ('POST', Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/$galleryId/comments/$commentId'), {'_method': 'DELETE'}),
      ('POST', Uri.parse('${ApiConfig.baseUrl}${ApiConfig.engagementGalleriesPrefix}/comments/$commentId'), {'_method': 'DELETE'}),
      ('POST', Uri.parse('${ApiConfig.baseUrl}$baseEngagement/comments/$commentId'), {'_method': 'DELETE'}),
      ('POST', Uri.parse('${ApiConfig.baseUrl}/api/public/galleries/$galleryId/comments/$commentId'), {'_method': 'DELETE'}),
      ('POST', Uri.parse('${ApiConfig.baseUrl}/api/comments/$commentId'), {'_method': 'DELETE'}),
      ('POST', Uri.parse('${ApiConfig.baseUrl}/api/public/comments/$commentId'), {'_method': 'DELETE'}),
    ];

    http.Response? last;
    for (final attempt in attempts) {
      final method = attempt.$1; final uri = attempt.$2; final body = attempt.$3;
      debugPrint('[GALLERY] deleteComment try: $method $uri');
      late http.Response res;
      if (method == 'DELETE') {
        res = await http.delete(uri, headers: {...headers, 'Accept': 'application/json'});
      } else {
        // Try POST with form body and X-HTTP-Method-Override header
        res = await http.post(
          uri,
          headers: {
            ...headers,
            'Accept': 'application/json',
            'X-HTTP-Method-Override': 'DELETE',
          },
          body: body,
        );
      }
      last = res;
      debugPrint('[GALLERY] deleteComment response: ${res.statusCode} ${res.body}');
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return (true, res.statusCode, 'OK');
      }
      if (res.statusCode != 404) {
        break;
      }
    }
    final res = last;
    if (res == null) return (false, 0, 'Gagal menghapus komentar');
    String msg;
    try {
      final body = json.decode(res.body);
      if (body is Map && body['message'] is String) {
        msg = body['message'] as String;
      } else {
        msg = 'Gagal menghapus komentar';
      }
    } catch (_) {
      msg = 'Gagal menghapus komentar';
    }
    return (false, res.statusCode, msg);
  }
}