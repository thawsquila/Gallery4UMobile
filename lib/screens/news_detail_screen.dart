import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/news_service.dart';
import '../services/auth_service.dart';
import '../widgets/stable_network_image.dart';
import '../config/api_config.dart';
import 'package:flutter/services.dart';

class NewsDetailScreen extends StatefulWidget {
  const NewsDetailScreen({super.key});

  @override
  State<NewsDetailScreen> createState() => _NewsDetailScreenState();
}

class _NewsDetailScreenState extends State<NewsDetailScreen> {
  final _service = NewsService();
  final _auth = AuthService();
  late Future<NewsItem> _future;
  int _views = 0;
  final TextEditingController _commentCtrl = TextEditingController();
  bool _sending = false;
  bool _loadingComments = false;
  List<Map<String, dynamic>> _commentList = [];
  final GlobalKey _commentsSectionKey = GlobalKey();
  bool _isLoggedIn = false;
  int? _currentUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkLoginStatus();
    final int id = ModalRoute.of(context)!.settings.arguments as int;
    _future = _service.getNewsDetail(id).then((n) async {
      try {
        final v = await _service.incrementViews(n.id);
        if (mounted) setState(() { _views = v > 0 ? v : (_views + 1); });
      } catch (_) {}
      // preload comments
      _loadComments(n.id);
      return n;
    });
  }

  Future<void> _deleteComment(int postId, int commentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Komentar'),
        content: const Text('Apakah Anda yakin ingin menghapus komentar ini?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), style: TextButton.styleFrom(foregroundColor: Colors.red), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final ok = await _service.deleteComment(postId: postId, commentId: commentId);
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Komentar berhasil dihapus')));
        await _loadComments(postId);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal menghapus komentar')));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Terjadi kesalahan saat menghapus komentar')));
    }
  }

  Future<void> _checkLoginStatus() async {
    final token = await _auth.getToken();
    if (mounted) {
      setState(() { _isLoggedIn = token != null && token.isNotEmpty; });
    }
    if (_isLoggedIn) {
      try {
        final result = await _auth.currentUser();
        if (result.$1 && result.$2 != null) {
          final uid = result.$2!['id'];
          if (mounted) setState(() { _currentUserId = uid is int ? uid : int.tryParse('$uid'); });
        }
      } catch (_) {}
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
      final list = await _service.getComments(id);
      if (!mounted) return;
      setState(() { _commentList = list; });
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
      final res = await _service.addComment(id: id, content: text);
      if (!mounted) return;
      if (res.$1) {
        _commentCtrl.clear();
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


  String _formatNewsDate(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    DateTime? dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    final u = dt.toUtc();
    String p2(int n) => n.toString().padLeft(2, '0');
    String p6(int n) => n.toString().padLeft(6, '0');
    return '${u.year}-${p2(u.month)}-${p2(u.day)}T${p2(u.hour)}:${p2(u.minute)}:${p2(u.second)}.${p6(u.microsecond)}Z';
  }


  @override
  Widget build(BuildContext context) {
    return FutureBuilder<NewsItem>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            body: const Center(child: Text('Error loading news')),
          );
        }
        final n = snapshot.data!;
        final bottomPad = MediaQuery.of(context).viewPadding.bottom + 24;
        return Scaffold(
          body: Stack(
            children: [
              // Scrollable content below header
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, 160, 16, bottomPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: (n.imageUrl != null && n.imageUrl!.isNotEmpty)
                            ? StableNetworkImage(imageUrl: n.imageUrl!, fit: BoxFit.cover)
                            : Container(color: const Color(0xFFE5ECF6)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      n.title, 
                      style: GoogleFonts.poppins(
                        fontSize: 20, 
                        fontWeight: FontWeight.w800, 
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatNewsDate(n.date), 
                      style: GoogleFonts.poppins(
                        color: AppColors.primaryAccent,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.remove_red_eye, size: 16, color: AppColors.primaryAccent),
                        const SizedBox(width: 6),
                        Text('$_views', style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
                        const SizedBox(width: 16),
                        IconButton(
                          onPressed: () {
                            final ctx = _commentsSectionKey.currentContext;
                            if (ctx != null) {
                              Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                            }
                          },
                          icon: const Icon(Icons.chat_bubble_outline, color: AppColors.primaryAccent, size: 18),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        ),
                        Text('${_commentList.length}', style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      n.summary ?? '-',
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        height: 1.6,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('Bagikan Artikel', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _ShareButton(
                          color: const Color(0xFF1877F2),
                          icon: Icons.facebook,
                          label: 'Facebook',
                          onTap: () async {
                            final link = '${ApiConfig.baseUrl}${ApiConfig.newsDetailPath}/${n.id}';
                            await Clipboard.setData(ClipboardData(text: link));
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link artikel disalin. Tempel di Facebook untuk membagikan.')));
                          },
                        ),
                        _ShareButton(
                          color: const Color(0xFF1DA1F2),
                          icon: Icons.alternate_email,
                          label: 'Twitter',
                          onTap: () async {
                            final link = '${ApiConfig.baseUrl}${ApiConfig.newsDetailPath}/${n.id}';
                            await Clipboard.setData(ClipboardData(text: link));
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link artikel disalin. Tempel di Twitter untuk membagikan.')));
                          },
                        ),
                        _ShareButton(
                          color: const Color(0xFF25D366),
                          icon: Icons.chat_bubble_outline,
                          label: 'WhatsApp',
                          onTap: () async {
                            final link = '${ApiConfig.baseUrl}${ApiConfig.newsDetailPath}/${n.id}';
                            await Clipboard.setData(ClipboardData(text: link));
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link artikel disalin. Tempel di WhatsApp untuk membagikan.')));
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Divider(key: ValueKey('divider_before_comments')),
                    Container(key: _commentsSectionKey, alignment: Alignment.centerLeft, child: Text('Komentar', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary))),
                    const SizedBox(height: 10),
                    if (_loadingComments)
                      const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 12), child: CircularProgressIndicator()))
                    else if (_commentList.isEmpty)
                      Text('Belum ada komentar', style: GoogleFonts.poppins(color: AppColors.primaryAccent))
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _commentList.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final c = _commentList[i];
                          final dynamic user = c['user'];
                          String author = (c['author'] ?? (user is Map ? (user['name'] ?? 'Pengguna') : 'Pengguna')).toString();
                          String content = (c['content'] ?? c['komentar'] ?? '').toString();
                          String? avatarUrl = (user is Map ? (user['avatar_url'] ?? user['avatarUrl'] ?? user['avatar']) : null)?.toString();
                          if (avatarUrl != null && (avatarUrl.isEmpty || avatarUrl == 'null')) avatarUrl = null;
                          // Normalize common public paths
                          if (avatarUrl != null) {
                            // If only a filename like "abc.png", default to /avatars/
                            final isFilenameOnly = !avatarUrl.contains('/') && avatarUrl.contains('.');
                            if (isFilenameOnly) {
                              avatarUrl = '/avatars/$avatarUrl';
                            }
                            // Map possible stored values to public URL paths
                            if (avatarUrl.contains('/storage/avatars/')) {
                              avatarUrl = avatarUrl.replaceFirst('/storage/avatars/', '/avatars/');
                            } else if (avatarUrl.contains('storage/avatars/')) {
                              avatarUrl = avatarUrl.replaceFirst('storage/avatars/', '/avatars/');
                            } else if (avatarUrl.contains('public/avatars/')) {
                              avatarUrl = avatarUrl.replaceFirst('public/avatars/', '/avatars/');
                            } else if (avatarUrl.contains('public/avatar/')) {
                              avatarUrl = avatarUrl.replaceFirst('public/avatar/', '/avatars/');
                            } else if (avatarUrl.startsWith('avatars/')) {
                              avatarUrl = '/$avatarUrl';
                            } else if (avatarUrl.startsWith('images/avatars/')) {
                              avatarUrl = '/$avatarUrl';
                            }
                            // Prefix baseUrl if still relative
                            if (!avatarUrl.startsWith('http')) {
                              if (!avatarUrl.startsWith('/')) avatarUrl = '/$avatarUrl';
                              avatarUrl = '${ApiConfig.baseUrl}$avatarUrl';
                            }
                          }
                          int? toInt(dynamic v){ if(v==null) return null; if(v is int) return v; return int.tryParse('$v'); }
                          int? commentUserId;
                          if (user is Map) {
                            final uid = user['id'] ?? user['user_id'] ?? user['userId'] ?? user['author_id'] ?? user['authorId'];
                            commentUserId = toInt(uid);
                          }
                          commentUserId ??= toInt(c['user_id'] ?? c['userId'] ?? c['author_id'] ?? c['authorId']);
                          final isOwner = _currentUserId != null && commentUserId != null && _currentUserId == commentUserId;

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: const Color(0xFFEAF3FF),
                                child: avatarUrl == null
                                    ? const Icon(Icons.person, size: 16, color: AppColors.primary)
                                    : ClipOval(
                                        child: StableNetworkImage(
                                          imageUrl: avatarUrl,
                                          width: 32,
                                          height: 32,
                                          fit: BoxFit.cover,
                                          cacheWidth: 64,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(author, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                    const SizedBox(height: 2),
                                    Text(content, style: GoogleFonts.poppins(height: 1.5)),
                                    Row(
                                      children: [
                                        if (_isLoggedIn)
                                          TextButton(
                                            onPressed: () {},
                                            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0,0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                                            child: const Text('Balas'),
                                          ),
                                        if (isOwner) ...[
                                          const SizedBox(width: 8),
                                          TextButton(
                                            onPressed: () {
                                              final cid = toInt(c['id']);
                                              final int postId = n.id;
                                              if (cid != null) {
                                                _deleteComment(postId, cid);
                                              }
                                            },
                                            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0,0), tapTargetSize: MaterialTapTargetSize.shrinkWrap, foregroundColor: Colors.red),
                                            child: const Text('Hapus'),
                                          ),
                                        ]
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    const SizedBox(height: 12),
                    if (!_isLoggedIn) ...[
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
                                onPressed: () => Navigator.pushNamed(context, '/login'),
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
                    ] else ...[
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
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 44,
                            width: 44,
                            child: ElevatedButton(
                              onPressed: _sending ? null : () => _sendComment(n.id),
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
                    ],
                  ],
                ),
              ),

              // Gradient header (same style as list page)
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

              // Top bar: back + centered title + right spacer to keep title perfectly centered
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
                              onTap: () => Navigator.of(context).pop(),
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
                                'Berita',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          // Right spacer same width as back button to keep visual centering
                          const SizedBox(
                            width: 48,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShareButton extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ShareButton({required this.color, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: Colors.white),
        label: Text(label, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
        ),
      ),
    );
  }
}
