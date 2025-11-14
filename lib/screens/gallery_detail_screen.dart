import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/api_config.dart';
import '../theme/app_theme.dart';
import '../services/gallery_service.dart';
import '../services/auth_service.dart';
import '../services/sound_service.dart';
import '../widgets/stable_network_image.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class GalleryDetailScreen extends StatefulWidget {
  const GalleryDetailScreen({super.key});

  @override
  State<GalleryDetailScreen> createState() => _GalleryDetailScreenState();
}

class _GalleryDetailScreenState extends State<GalleryDetailScreen> {
  final GalleryService _galleryService = GalleryService();
  final AuthService _authService = AuthService();
  final SoundService _soundService = SoundService();
  late Future<GalleryItem> _galleryDetail;
  bool _isLoading = true;
  int _views = 0;
  int _likes = 0;
  int _comments = 0;
  bool _liked = false;
  int _initialLikes = 0;
  int _initialComments = 0;
  final TextEditingController _commentCtrl = TextEditingController();
  bool _sending = false;
  bool _loadingComments = false;
  List<Map<String, dynamic>> _commentList = [];
  int? _replyToId;
  String? _replyToName;
  bool _isLoggedIn = false;
  int? _currentUserId;
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkLoginStatus();
    final int galleryId = ModalRoute.of(context)!.settings.arguments as int;
    _galleryDetail = _galleryService.getGalleryDetail(galleryId).then((it) async {
      // Prime counters from server first
      _views = it.views; 
      _likes = it.likes; 
      _comments = it.comments; 
      _liked = it.liked;
      _initialLikes = _likes;
      _initialComments = _comments;
      
      // Override with local cache if exists (cache is source of truth for likes and comments)
      try {
        final sp = await SharedPreferences.getInstance();
        final likedKey = 'gallery_like_${it.id}';
        final likeCountKey = 'gallery_like_count_${it.id}';
        final commentCountKey = 'gallery_comment_count_${it.id}';
        
        debugPrint('[LOAD] Server values: liked=${it.liked}, likes=${it.likes}, comments=${it.comments}');
        
        // Always prefer cached values over server values
        if (sp.containsKey(likedKey)) {
          _liked = sp.getBool(likedKey) ?? it.liked;
          debugPrint('[LOAD] Using cached liked: $_liked');
        }
        if (sp.containsKey(likeCountKey)) {
          _likes = sp.getInt(likeCountKey) ?? it.likes;
          debugPrint('[LOAD] Using cached likes: $_likes');
        }
        if (sp.containsKey(commentCountKey)) {
          _comments = sp.getInt(commentCountKey) ?? it.comments;
          debugPrint('[LOAD] Using cached comments: $_comments');
        }
      } catch (_) {}
      // increment views backend
      try {
        final v = await _galleryService.incrementViews(it.id);
        if (mounted) setState(() { _views = v > 0 ? v : (_views + 1); });
      } catch (_) {}
      // load comments list
      await _loadComments(it.id);
      return it;
    });
    _isLoading = false;
  }

  void _openPhotoViewer({required List<String> photos, required int startIndex}) {
    if (photos.isEmpty) return;
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        pageBuilder: (_, __, ___) => _PhotoViewer(
          photos: photos,
          initialIndex: startIndex.clamp(0, photos.length - 1),
          onDownload: _downloadImage,
        ),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  Future<void> _checkLoginStatus() async {
    final token = await _authService.getToken();
    if (mounted) {
      setState(() {
        _isLoggedIn = token != null && token.isNotEmpty;
      });
    }
    
    // Get current user ID for comment ownership check
    if (_isLoggedIn) {
      try {
        final result = await _authService.currentUser();
        if (result.$1 && result.$2 != null) {
          final userId = result.$2!['id'];
          if (mounted) {
            setState(() {
              _currentUserId = userId is int ? userId : int.tryParse('$userId');
            });
          }
        }
      } catch (_) {}
    }
  }

  String _formatIndoDateLower(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return '';
    DateTime? dt = DateTime.tryParse(v);
    if (dt == null) {
      final parts = v.split(RegExp(r'[-T/: ]'));
      if (parts.length >= 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          dt = DateTime(y, m, d);
        }
      }
    }
    if (dt == null) return v;
    const months = ['januari','februari','maret','april','mei','juni','juli','agustus','september','oktober','november','desember'];
    return '${dt.day} ${months[dt.month-1]} ${dt.year}';
  }

  Future<void> _handlePop() async {
    final changed = _likes != _initialLikes || _comments != _initialComments;
    if (!mounted) return;
    if (changed) {
      Navigator.of(context).pop({'updated': true});
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadComments(int id) async {
    if (mounted) setState(() { _loadingComments = true; });
    try {
      final list = await _galleryService.getComments(id);
      if (!mounted) return;
      final newCount = list.length;
      setState(() {
        _commentList = list;
        _comments = newCount;
      });
      
      // Save comment count to cache
      try {
        final sp = await SharedPreferences.getInstance();
        await sp.setInt('gallery_comment_count_$id', newCount);
        debugPrint('[COMMENT] Cached comment count: $newCount for gallery $id');
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      setState(() { _commentList = []; });
    } finally {
      if (mounted) setState(() { _loadingComments = false; });
    }
  }

  Future<void> _sendComment(int id) async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() { _sending = true; });
    try {
      final res = await _galleryService.addComment(id: id, content: text, parentId: _replyToId);
      if (!mounted) return;
      if (res.$1) {
        _commentCtrl.clear();
        _replyToId = null; _replyToName = null;
        await _loadComments(id);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal mengirim komentar. Pastikan Anda sudah login.')));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Terjadi kesalahan saat mengirim komentar')));
    } finally {
      if (mounted) setState(() { _sending = false; });
    }
  }

  Future<void> _deleteComment(int galleryId, int commentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Komentar'),
        content: const Text('Apakah Anda yakin ingin menghapus komentar ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    
    if (confirmed != true) return;
    
    try {
      final res = await _galleryService.deleteComment(galleryId: galleryId, commentId: commentId);
      if (!mounted) return;
      if (res.$1) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Komentar berhasil dihapus')));
        await _loadComments(galleryId);
      } else {
        final msg = res.$3.isNotEmpty ? res.$3 : 'Gagal menghapus komentar';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$msg (${res.$2})')));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Terjadi kesalahan saat menghapus komentar')));
    }
  }

  Future<void> _downloadImage(String url) async {
    try {
      var granted = false;
      if (await Permission.photos.isDenied || await Permission.photos.isRestricted) {
        final st = await Permission.photos.request();
        granted = st.isGranted;
      } else if (await Permission.photos.isGranted) {
        granted = true;
      }
      if (!granted) {
        final st2 = await Permission.storage.request();
        granted = st2.isGranted;
      }
      if (!granted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Izin menyimpan ditolak')));
        return;
      }

      final resp = await http.get(Uri.parse(url));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        await Gal.putImageBytes(
          resp.bodyBytes,
          name: 'galeri_${DateTime.now().millisecondsSinceEpoch}',
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto disimpan ke galeri')));
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal mengunduh foto')));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Terjadi kesalahan saat menyimpan foto')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handlePop();
      },
      child: Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : FutureBuilder<GalleryItem>(
              future: _galleryDetail,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Gagal memuat detail galeri'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              final int galleryId = ModalRoute.of(context)!.settings.arguments as int;
                              _galleryDetail = _galleryService.getGalleryDetail(galleryId);
                            });
                          },
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  );
                } else if (!snapshot.hasData) {
                  return const Center(child: Text('Data tidak ditemukan'));
                }

                final item = snapshot.data!;
                final photos = item.photos.isNotEmpty
                    ? item.photos
                    : (item.imageUrl.isNotEmpty ? [item.imageUrl] : <String>[]);

                final bottomPad = MediaQuery.of(context).viewPadding.bottom + 24;
                return Stack(
                  children: [
                    // Gradient header (same style as news detail)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: Container(
                        height: 140,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFF7D95A7),
                              Color(0xFF495866),
                            ],
                            stops: [0.0, 1.0],
                          ),
                        ),
                      ),
                    ),

                    // Top bar: back + centered title + right spacer
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8.0, left: 8, right: 8),
                          child: SizedBox(
                            height: 48,
                            child: Row(
                              children: [
                                Material(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: _handlePop,
                                    child: const Padding(
                                      padding: EdgeInsets.all(10),
                                      child: Icon(Icons.arrow_back, color: Colors.white),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      'Galeri',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 48),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Scrollable content
                    ListView(
                      padding: EdgeInsets.fromLTRB(16, 160, 16, bottomPad),
                      children: [
                        // Header hero image (tap to preview)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            height: (MediaQuery.of(context).size.width - 32) * 9 / 16,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    final all = photos.isNotEmpty ? photos : (item.imageUrl.isNotEmpty ? [item.imageUrl] : <String>[]);
                                    _openPhotoViewer(photos: all, startIndex: 0);
                                  },
                                  child: item.imageUrl.isNotEmpty
                                      ? StableNetworkImage(imageUrl: item.imageUrl, fit: BoxFit.cover)
                                      : Container(color: const Color(0xFFE5ECF6)),
                                ),
                                Positioned(
                                  right: 10,
                                  top: 10,
                                  child: Material(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(24),
                                    child: InkWell(
                                      onTap: () => _downloadImage(item.imageUrl),
                                      borderRadius: BorderRadius.circular(24),
                                      child: const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Icon(Icons.download_rounded, color: AppColors.primary),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(item.title,
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary)),
                        const SizedBox(height: 4),
                        Text('${_formatIndoDateLower(item.date)} • ${item.category}',
                            style: const TextStyle(color: AppColors.primaryAccent)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.remove_red_eye,
                                size: 16, color: AppColors.primaryAccent),
                            const SizedBox(width: 6),
                            Text('$_views', style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(width: 16),
                            IconButton(
                              onPressed: () async {
                                final ctx = context;
                                final prevLiked = _liked;
                                final prevLikes = _likes;
                                
                                // Optimistic update instantly
                                final newLiked = !prevLiked;
                                final newLikes = newLiked ? prevLikes + 1 : (prevLikes > 0 ? prevLikes - 1 : 0);
                                
                                debugPrint('[LIKE] Before: liked=$prevLiked, likes=$prevLikes');
                                debugPrint('[LIKE] After: liked=$newLiked, likes=$newLikes');
                                
                                setState(() {
                                  _liked = newLiked;
                                  _likes = newLikes;
                                });
                                
                                // Play sound effect
                                if (newLiked) {
                                  _soundService.playLikeSound();
                                } else {
                                  _soundService.playUnlikeSound();
                                }
                                
                                // Save to local cache immediately
                                try {
                                  final sp = await SharedPreferences.getInstance();
                                  await sp.setBool('gallery_like_${item.id}', newLiked);
                                  await sp.setInt('gallery_like_count_${item.id}', newLikes);
                                } catch (_) {}
                                
                                try {
                                  // Call API to persist on server
                                  await _galleryService.toggleLike(item.id);
                                  // Don't update UI from server response, keep optimistic values
                                } catch (e) {
                                  // Revert on failure
                                  if (mounted) {
                                    setState(() {
                                      _liked = prevLiked;
                                      _likes = prevLikes;
                                    });
                                  }
                                  // Revert cache too
                                  try {
                                    final sp = await SharedPreferences.getInstance();
                                    await sp.setBool('gallery_like_${item.id}', prevLiked);
                                    await sp.setInt('gallery_like_count_${item.id}', prevLikes);
                                  } catch (_) {}
                                  
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      const SnackBar(content: Text('Gagal mengubah like. Pastikan Anda sudah login.'))
                                    );
                                  }
                                }
                              },
                              icon: Icon(
                                  _liked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: _liked ? Color(0xFFE91E63) : AppColors.primaryAccent,
                                  size: 20),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 32, minHeight: 32),
                            ),
                            Text('$_likes', style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(width: 16),
                            IconButton(
                              onPressed: () async {
                                final ctx = context;
                                await _loadComments(item.id);
                                if (!ctx.mounted) return;
                                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Komentar ditampilkan di bagian bawah.')));
                              },
                              icon: const Icon(Icons.chat_bubble_outline,
                                  color: AppColors.primaryAccent, size: 18),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                  minWidth: 32, minHeight: 32),
                            ),
                            Text('$_comments', style: const TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (item.description.isNotEmpty) Text(item.description),
                        const SizedBox(height: 16),
                        Row(
                          children: const [
                            SizedBox(width: 6),
                            Text('Koleksi Foto',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (photos.isEmpty)
                          Container(
                            height: 120,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.muted
                                      .withValues(alpha: 0.06),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                )
                              ],
                            ),
                            child: const Text('Belum ada foto lain'),
                          )
                        else
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              final gap = 12.0;
                              final colW = (width - gap) / 2;
                              final left = <Widget>[];
                              final right = <Widget>[];
                              for (var i = 0; i < photos.length; i++) {
                                final h = 120.0 + (i % 3) * 40.0;
                                final card = GestureDetector(
                                  onTap: () => _openPhotoViewer(photos: photos, startIndex: i),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: SizedBox(
                                      height: h,
                                      child: Stack(
                                        children: [
                                          Positioned.fill(
                                            child: StableNetworkImage(
                                              imageUrl: photos[i],
                                              width: colW,
                                              height: h,
                                              fit: BoxFit.cover,
                                              cacheWidth: 600,
                                            ),
                                          ),
                                          Positioned(
                                            right: 8,
                                            top: 8,
                                            child: Material(
                                              color: Colors.white.withValues(alpha: 0.9),
                                              borderRadius: BorderRadius.circular(22),
                                              child: InkWell(
                                                onTap: () => _downloadImage(photos[i]),
                                                borderRadius: BorderRadius.circular(22),
                                                child: const Padding(
                                                  padding: EdgeInsets.all(6),
                                                  child: Icon(Icons.download_rounded, size: 18, color: AppColors.primary),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                                (i.isEven ? left : right).add(card);
                                (i.isEven ? left : right)
                                    .add(const SizedBox(height: 12));
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: Column(children: left)),
                                  SizedBox(width: gap),
                                  Expanded(child: Column(children: right)),
                                ],
                              );
                            },
                          ),

                        const SizedBox(height: 20),
                        // Share section moved here (after photos)
                        Row(
                          children: [
                            const Icon(Icons.share_outlined, color: AppColors.primaryAccent),
                            const SizedBox(width: 8),
                            const Text('Bagikan Galeri', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            SizedBox(
                              height: 40,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  final ctx = context;
                                  final link = '${ApiConfig.baseUrl}${ApiConfig.galleryDetailPath}/${item.id}';
                                  final url = Uri.parse('https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(link)}');
                                  final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
                                  if (!ok) {
                                    await Clipboard.setData(ClipboardData(text: link));
                                    if (!ctx.mounted) return;
                                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Link disalin. Tempel di Facebook untuk membagikan.')));
                                  }
                                },
                                icon: const Icon(Icons.facebook, size: 18, color: Colors.white),
                                label: const Text('Facebook', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1877F2), padding: const EdgeInsets.symmetric(horizontal: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
                              ),
                            ),
                            SizedBox(
                              height: 40,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  final ctx = context;
                                  final link = '${ApiConfig.baseUrl}${ApiConfig.galleryDetailPath}/${item.id}';
                                  final text = Uri.encodeComponent(item.title);
                                  final url = Uri.parse('https://twitter.com/intent/tweet?text=$text&url=${Uri.encodeComponent(link)}');
                                  final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
                                  if (!ok) {
                                    await Clipboard.setData(ClipboardData(text: link));
                                    if (!ctx.mounted) return;
                                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Link disalin. Tempel di Twitter/X untuk membagikan.')));
                                  }
                                },
                                icon: const Icon(Icons.alternate_email, size: 18, color: Colors.white),
                                label: const Text('Twitter', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1DA1F2), padding: const EdgeInsets.symmetric(horizontal: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
                              ),
                            ),
                            SizedBox(
                              height: 40,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  final ctx = context;
                                  final link = '${ApiConfig.baseUrl}${ApiConfig.galleryDetailPath}/${item.id}';
                                  final text = Uri.encodeComponent('${item.title} - $link');
                                  final url = Uri.parse('https://wa.me/?text=$text');
                                  final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
                                  if (!ok) {
                                    await Clipboard.setData(ClipboardData(text: link));
                                    if (!ctx.mounted) return;
                                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Link disalin. Tempel di WhatsApp untuk membagikan.')));
                                  }
                                },
                                icon: const Icon(Icons.chat_bubble_outline, size: 18, color: Colors.white),
                                label: const Text('WhatsApp', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366), padding: const EdgeInsets.symmetric(horizontal: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        const Divider(),
                        const Text('Komentar', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                        const SizedBox(height: 10),
                        if (_loadingComments)
                          const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 12), child: CircularProgressIndicator()))
                        else if (_commentList.isEmpty)
                          const Text('Belum ada komentar', style: TextStyle(color: AppColors.primaryAccent))
                        else ...(){
                          // Build one-level threaded comments: roots + direct children
                          int? toInt(dynamic v){ if(v==null) return null; if(v is int) return v; return int.tryParse('$v'); }
                          final children = <int, List<Map<String,dynamic>>>{};
                          final roots = <Map<String,dynamic>>[];
                          for(final c in _commentList){
                            final pid = toInt(c['parent_id'] ?? c['parentId'] ?? c['parent'] ?? c['reply_to']);
                            if(pid==null || pid==0){ roots.add(c); }
                            else{ (children[pid] ??= <Map<String,dynamic>>[]).add(c); }
                          }
                          Widget buildItem(Map<String,dynamic> c, {bool isReply=false}){
                            final dynamic user = c['user'];
                            String author = (c['author'] ?? (user is Map ? (user['name'] ?? 'Pengguna') : 'Pengguna')).toString();
                            String content = (c['content'] ?? c['komentar'] ?? '').toString();
                            
                            // Check if current user owns this comment
                            int? commentUserId;
                            if (user is Map) {
                              final uid = user['id'];
                              commentUserId = uid is int ? uid : int.tryParse('$uid');
                            } else if (c['user_id'] != null) {
                              final uid = c['user_id'];
                              commentUserId = uid is int ? uid : int.tryParse('$uid');
                            }
                            final isOwner = _currentUserId != null && commentUserId != null && _currentUserId == commentUserId;
                            
                            String? avatar;
                            if (user is Map) {
                              final dynamic a = user['avatar_url'] ?? user['avatar'] ?? user['photo'] ?? user['profile_photo_url'] ?? user['image_url'] ?? user['picture'];
                              avatar = a?.toString();
                              if (avatar != null && avatar.isNotEmpty && !avatar.startsWith('http')) {
                                avatar = avatar.startsWith('/') ? '${ApiConfig.baseUrl}$avatar' : '${ApiConfig.baseUrl}/$avatar';
                              }
                            } else if (c['avatar'] != null) {
                              avatar = c['avatar'].toString();
                              if (avatar.isNotEmpty && !avatar.startsWith('http')) {
                                avatar = avatar.startsWith('/') ? '${ApiConfig.baseUrl}$avatar' : '${ApiConfig.baseUrl}/$avatar';
                              }
                            }
                            final leading = (avatar != null && avatar.isNotEmpty)
                                ? CircleAvatar(
                                    radius: 16,
                                    backgroundColor: const Color(0xFFEAF3FF),
                                    child: ClipOval(
                                      child: StableNetworkImage(
                                        imageUrl: avatar,
                                        width: 32,
                                        height: 32,
                                        fit: BoxFit.cover,
                                        cacheWidth: 64,
                                      ),
                                    ),
                                  )
                                : const CircleAvatar(radius: 16, backgroundColor: Color(0xFFEAF3FF), child: Icon(Icons.person, size: 16, color: AppColors.primary));
                            final row = Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                leading,
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(author, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                      const SizedBox(height: 2),
                                      Text(content, style: TextStyle(height: 1.5, color: isReply ? AppColors.primaryAccent : null)),
                                      Row(
                                        children: [
                                          if (_isLoggedIn)
                                            TextButton(
                                              onPressed: (){
                                                setState((){ _replyToId = toInt(c['id']); _replyToName = author; });
                                              },
                                              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                              child: const Text('Balas'),
                                            ),
                                          if (isOwner) ...[
                                            const SizedBox(width: 8),
                                            TextButton(
                                              onPressed: () async {
                                                final commentId = toInt(c['id']);
                                                if (commentId != null) {
                                                  await _deleteComment(item.id, commentId);
                                                }
                                              },
                                              style: TextButton.styleFrom(
                                                padding: EdgeInsets.zero,
                                                minimumSize: const Size(0, 0),
                                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                foregroundColor: Colors.red,
                                              ),
                                              child: const Text('Hapus'),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                            return Padding(
                              padding: EdgeInsets.only(left: isReply ? 36 : 0, bottom: 12),
                              child: row,
                            );
                          }
                          final widgets = <Widget>[];
                          for(final r in roots){
                            widgets.add(buildItem(r));
                            final kids = children[toInt(r['id']) ?? -1] ?? const [];
                            for(final k in kids){ widgets.add(buildItem(k, isReply: true)); }
                          }
                          return widgets;
                        }(),

                        const SizedBox(height: 12),
                        if (_isLoggedIn) ...[
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _commentCtrl,
                                  maxLines: 3,
                                  minLines: 1,
                                  decoration: InputDecoration(
                                    hintText: 'Tulis komentar...',
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                                    focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)), borderSide: BorderSide(color: AppColors.primary)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                height: 44,
                                width: 44,
                                child: ElevatedButton(
                                  onPressed: _sending ? null : () async {
                                    final int galleryId = ModalRoute.of(context)!.settings.arguments as int;
                                    await _sendComment(galleryId);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    shape: const CircleBorder(),
                                    backgroundColor: const Color(0xFF495866),
                                  ),
                                  child: _sending ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send, size: 18),
                                ),
                              ),
                            ],
                          ),
                          if(_replyToId != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(color: const Color(0xFFEAF3FF), borderRadius: BorderRadius.circular(10)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Membalas ${_replyToName ?? ''}', style: const TextStyle(color: AppColors.primary)),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: (){ setState((){ _replyToId = null; _replyToName = null; }); },
                                    child: const Icon(Icons.close, size: 16, color: AppColors.primaryAccent),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              children: [
                                const Icon(Icons.lock_outline, size: 32, color: AppColors.primaryAccent),
                                const SizedBox(height: 8),
                                const Text(
                                  'Login dulu untuk berkomentar',
                                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      Navigator.pushNamed(context, '/login');
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF495866),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                    child: const Text('Login Sekarang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),

                    // Gradient header
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: Container(
                        height: 140,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFF7D95A7),
                              Color(0xFF495866),
                            ],
                            stops: [0.0, 1.0],
                          ),
                        ),
                      ),
                    ),

                    // Top bar with back button and centered title
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: SafeArea(
                        child: Padding(
                          padding:
                              const EdgeInsets.only(top: 8.0, left: 8, right: 8),
                          child: SizedBox(
                            height: 48,
                            child: Stack(
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Material(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: () => _handlePop(),
                                      child: const Padding(
                                        padding: EdgeInsets.all(10),
                                        child: Icon(Icons.arrow_back,
                                            color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    'Galeri',
                                    style: GoogleFonts.poppins(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
      ),
    );
  }
}

class _PhotoViewer extends StatefulWidget {
  final List<String> photos;
  final int initialIndex;
  final Future<void> Function(String url) onDownload;

  const _PhotoViewer({
    required this.photos,
    required this.initialIndex,
    required this.onDownload,
  });

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            onPageChanged: (i) => setState(() => _index = i),
            itemCount: widget.photos.length,
            itemBuilder: (context, i) {
              final url = widget.photos[i];
              return InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Center(
                  child: StableNetworkImage(
                    imageUrl: url,
                    fit: BoxFit.contain,
                  ),
                ),
              );
            },
          ),
          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  Material(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: const Padding(
                        padding: EdgeInsets.all(10),
                        child: Icon(Icons.close, color: Colors.white),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Material(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => widget.onDownload(widget.photos[_index]),
                      child: const Padding(
                        padding: EdgeInsets.all(10),
                        child: Icon(Icons.download_rounded, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Indicator
          Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_index + 1} / ${widget.photos.length}',
                  style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
