import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/news_service.dart';
import '../services/event_service.dart';
import '../services/gallery_service.dart';
import '../widgets/stable_network_image.dart';
import '../services/auth_service.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../config/api_config.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.fromRGBO(214, 230, 246, 1.0), // very light blue
              Color.fromRGBO(200, 218, 236, 1.0),
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          children: [
            _Header(),
            const SizedBox(height: 16),
            _SectionTitle(title: 'Berita Terbaru', onSeeAll: () => Navigator.pushNamed(context, '/news')),
            const SizedBox(height: 12),
            const _NewsCarousel(),
            const SizedBox(height: 24),
            const _StatsRow(),
            const SizedBox(height: 24),
            _SectionTitle(title: 'Galeri Terbaru', onSeeAll: () => Navigator.pushNamed(context, '/gallery')),
            const SizedBox(height: 12),
            const _HomeGalleryMasonry(),
            const SizedBox(height: 24),
            _SectionTitle(title: 'Acara Terbaru', onSeeAll: () => Navigator.pushNamed(context, '/events')),
            const SizedBox(height: 12),
            const _EventsList(),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: const _BottomNavBar(),
    );
  }
}

class _HomeGalleryMasonry extends StatelessWidget {
  const _HomeGalleryMasonry();
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<GalleryItem>>(
      future: GalleryService().getGalleryItems(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 160, child: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Gagal memuat galeri', style: GoogleFonts.poppins()));
        }
        final data = (snapshot.data ?? const <GalleryItem>[]).take(8).toList();
        if (data.isEmpty) {
          return Center(child: Text('Belum ada galeri', style: GoogleFonts.poppins()));
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final colWidth = (width - 8) / 2; // 8 = gap
            final left = <Widget>[];
            final right = <Widget>[];
            for (var i = 0; i < data.length; i++) {
              final it = data[i];
              final h = 160.0; // fixed height for uniform cards
              final card = _GalleryCard(
                key: ValueKey('gallery_${it.id}'),
                width: colWidth,
                height: h,
                galleryId: it.id,
                title: it.title,
                date: it.date,
                imageUrl: it.imageUrl,
                views: it.views,
                likes: it.likes,
                comments: it.comments,
                liked: it.liked,
                onTap: () async {
                  await Navigator.pushNamed(context, '/gallery/detail', arguments: it.id);
                  // Card will auto-reload cache on rebuild
                },
              );
              (i.isEven ? left : right).add(card);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Column(children: [for (var w in left) ...[w, const SizedBox(height: 8)]])),
                const SizedBox(width: 8),
                Expanded(child: Column(children: [for (var w in right) ...[w, const SizedBox(height: 8)]])),
              ],
            );
          },
        );
      },
    );
  }
}

class _GalleryCard extends StatefulWidget {
  final int galleryId;
  final double width;
  final double height;
  final String title;
  final String date;
  final String imageUrl;
  final int views;
  final int likes;
  final int comments;
  final bool liked;
  final VoidCallback onTap;
  
  const _GalleryCard({
    super.key,
    required this.galleryId,
    required this.width,
    required this.height,
    required this.title,
    required this.date,
    required this.imageUrl,
    required this.views,
    required this.likes,
    required this.comments,
    required this.liked,
    required this.onTap,
  });

  @override
  State<_GalleryCard> createState() => _GalleryCardState();
}

class _GalleryCardState extends State<_GalleryCard> {
  late int _displayLikes;
  late bool _displayLiked;
  late int _displayComments;

  @override
  void initState() {
    super.initState();
    _displayLikes = widget.likes;
    _displayLiked = widget.liked;
    _displayComments = widget.comments;
    _loadCachedData();
  }

  @override
  void didUpdateWidget(_GalleryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.galleryId != widget.galleryId) {
      _displayLikes = widget.likes;
      _displayLiked = widget.liked;
      _displayComments = widget.comments;
      _loadCachedData();
    }
  }

  Future<void> _loadCachedData() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final likeCountKey = 'gallery_like_count_${widget.galleryId}';
      final likedKey = 'gallery_like_${widget.galleryId}';
      final commentCountKey = 'gallery_comment_count_${widget.galleryId}';
      
      if (sp.containsKey(likeCountKey) || sp.containsKey(likedKey) || sp.containsKey(commentCountKey)) {
        if (mounted) {
          setState(() {
            if (sp.containsKey(likeCountKey)) {
              _displayLikes = sp.getInt(likeCountKey) ?? widget.likes;
            }
            if (sp.containsKey(likedKey)) {
              _displayLiked = sp.getBool(likedKey) ?? widget.liked;
            }
            if (sp.containsKey(commentCountKey)) {
              _displayComments = sp.getInt(commentCountKey) ?? widget.comments;
            }
          });
        }
      }
    } catch (_) {}
  }

  String _formatDate(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return '-';
    DateTime? dt = DateTime.tryParse(v);
    if (dt == null) {
      final parts = v.split(RegExp(r'[-/]'));
      if (parts.length >= 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) dt = DateTime(y, m, d);
      }
    }
    if (dt == null) return v;
    const months = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
    return '${dt.day} ${months[dt.month-1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: widget.width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppColors.muted.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: widget.imageUrl.isNotEmpty
                  ? StableNetworkImage(
                      imageUrl: widget.imageUrl,
                      height: widget.height,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      cacheWidth: 400,
                    )
                  : Container(height: widget.height, width: double.infinity, color: const Color(0xFFE5ECF6)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                  const SizedBox(height: 2),
                  Text(_formatDate(widget.date), maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 12, color: AppColors.muted)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.remove_red_eye, size: 14, color: Color(0xFF6B7AA1)),
                      const SizedBox(width: 4),
                      Text('${widget.views}', style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6B7AA1))),
                      const SizedBox(width: 12),
                      Icon(_displayLiked ? Icons.favorite : Icons.favorite_border, size: 14, color: _displayLiked ? const Color(0xFFE91E63) : const Color(0xFF6B7AA1)),
                      const SizedBox(width: 4),
                      Text('$_displayLikes', style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6B7AA1))),
                      const SizedBox(width: 12),
                      const Icon(Icons.chat_bubble_outline, size: 14, color: Color(0xFF6B7AA1)),
                      const SizedBox(width: 4),
                      Text('$_displayComments', style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF6B7AA1))),
                    ],
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  String _normalizeAvatar(String raw) {
    final v = (raw).trim();
    if (v.isEmpty) return '';
    // absolute URL: still fix storage -> images
    if (v.startsWith('http://') || v.startsWith('https://')) {
      try {
        final u = Uri.parse(v);
        String p = u.path;
        if (p.startsWith('/')) p = p.substring(1);
        if (p.startsWith('public/storage/avatars/')) {
          p = p.replaceFirst('public/storage/avatars/', 'images/avatars/');
        } else if (p.startsWith('public/storage/')) {
          p = p.replaceFirst('public/storage/', 'images/');
        } else if (p.startsWith('storage/avatars/')) {
          p = p.replaceFirst('storage/avatars/', 'images/avatars/');
        } else if (p.startsWith('storage/')) {
          p = p.replaceFirst('storage/', 'images/');
        }
        if (p != u.path && p.isNotEmpty) {
          final base = ApiConfig.baseUrl;
          return '$base/$p';
        }
      } catch (_) {}
      return v;
    }
    String p = v;
    if (p.startsWith('/')) p = p.substring(1);
    if (p.startsWith('public/storage/avatars/')) {
      p = p.replaceFirst('public/storage/avatars/', 'images/avatars/');
    } else if (p.startsWith('public/storage/')) {
      p = p.replaceFirst('public/storage/', 'images/');
    } else if (p.startsWith('storage/avatars/')) {
      p = p.replaceFirst('storage/avatars/', 'images/avatars/');
    } else if (p.startsWith('storage/')) {
      p = p.replaceFirst('storage/', 'images/');
    } else if (!p.contains('/')) {
      p = 'images/avatars/$p';
    } else if (p.startsWith('avatars/')) {
      p = 'images/$p';
    }
    final base = ApiConfig.baseUrl;
    return '$base/$p';
  }

  Future<(String name, String dateLabel, String avatarUrl)> _loadHeader() async {
    final auth = AuthService();
    final token = await auth.getToken();
    String name = 'Guest';
    DateTime? last = await auth.getLastLogin();
    String avatarUrl = '';
    if (token != null) {
      final (ok, data, _) = await auth.currentUser();
      if (ok && data != null) {
        name = (data['name'] ?? data['nama'] ?? 'User').toString();
        final avatar = (data['avatar_url'] ?? data['avatar'] ?? '').toString();
        avatarUrl = _normalizeAvatar(avatar);
      }
      last ??= DateTime.now();
    } else {
      last = DateTime.now();
    }
    const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
    final label = '${months[last.month - 1]} ${last.day}, ${last.year}';
    return (name, label, avatarUrl);
  }

  @override
  Widget build(BuildContext context) {
    Future<void> showNotifications(BuildContext context) async {
      String fmt(String? raw) {
        if (raw == null || raw.isEmpty) return '-';
        DateTime? dt = DateTime.tryParse(raw);
        if (dt == null) return raw;
        const months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
        return '${dt.day} ${months[dt.month-1]} ${dt.year}';
      }
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) {
          return DefaultTabController(
            length: 3,
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * 0.75,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(width: 44, height: 5, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(3))),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        children: [
                          Text('Notifikasi', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
                          const Spacer(),
                          IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                        ],
                      ),
                    ),
                    const TabBar(
                      labelColor: Color(0xFF2D5587),
                      unselectedLabelColor: Color(0xFF6B7AA1),
                      tabs: [
                        Tab(text: 'Berita', icon: Icon(Icons.article_outlined)),
                        Tab(text: 'Event', icon: Icon(Icons.event_outlined)),
                        Tab(text: 'Galeri', icon: Icon(Icons.photo_library_outlined)),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          // Berita
                          FutureBuilder<List<NewsItem>>(
                            future: NewsService().getNews(),
                            builder: (c, s) {
                              if (s.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              final items = (s.data ?? const <NewsItem>[]).take(10).toList();
                              if (items.isEmpty) return const Center(child: Text('Belum ada berita'));
                              return ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: items.length,
                                separatorBuilder: (_, __) => const Divider(height: 16),
                                itemBuilder: (c, i) {
                                  final n = items[i];
                                  return ListTile(
                                    onTap: () => Navigator.pushNamed(context, '/news/detail', arguments: n.id),
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: n.imageUrl != null && n.imageUrl!.isNotEmpty
                                          ? StableNetworkImage(imageUrl: n.imageUrl!, width: 56, height: 56, fit: BoxFit.cover, cacheWidth: 200)
                                          : Container(width: 56, height: 56, color: const Color(0xFFE5ECF6)),
                                    ),
                                    title: Text(n.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                    subtitle: Text('${fmt(n.date)}\n${(n.summary ?? '').trim()}', maxLines: 2, overflow: TextOverflow.ellipsis),
                                    isThreeLine: true,
                                    trailing: const Icon(Icons.chevron_right),
                                  );
                                },
                              );
                            },
                          ),
                          // Events
                          FutureBuilder<List<EventItem>>(
                            future: EventService().getEvents(),
                            builder: (c, s) {
                              if (s.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              final items = (s.data ?? const <EventItem>[]).take(10).toList();
                              if (items.isEmpty) return const Center(child: Text('Belum ada event'));
                              return ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: items.length,
                                separatorBuilder: (_, __) => const Divider(height: 16),
                                itemBuilder: (c, i) {
                                  final e = items[i];
                                  return ListTile(
                                    onTap: () => Navigator.pushNamed(context, '/events/detail', arguments: e.id),
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: (e.imageUrl != null && e.imageUrl!.isNotEmpty)
                                          ? StableNetworkImage(imageUrl: e.imageUrl!, width: 56, height: 56, fit: BoxFit.cover, cacheWidth: 200)
                                          : Container(width: 56, height: 56, color: const Color(0xFFE5ECF6)),
                                    ),
                                    title: Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                    subtitle: Text('${fmt(e.date)}\n${(e.description ?? '').trim()}', maxLines: 2, overflow: TextOverflow.ellipsis),
                                    isThreeLine: true,
                                    trailing: const Icon(Icons.chevron_right),
                                  );
                                },
                              );
                            },
                          ),
                          // Gallery
                          FutureBuilder<List<GalleryItem>>(
                            future: GalleryService().getGalleryItems(),
                            builder: (c, s) {
                              if (s.connectionState == ConnectionState.waiting) {
                                return const Center(child: CircularProgressIndicator());
                              }
                              final items = (s.data ?? const <GalleryItem>[]).take(12).toList();
                              if (items.isEmpty) return const Center(child: Text('Belum ada galeri'));
                              return ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: items.length,
                                separatorBuilder: (_, __) => const Divider(height: 16),
                                itemBuilder: (c, i) {
                                  final g = items[i];
                                  return ListTile(
                                    onTap: () => Navigator.pushNamed(context, '/gallery/detail', arguments: g.id),
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: g.imageUrl.isNotEmpty
                                          ? StableNetworkImage(imageUrl: g.imageUrl, width: 56, height: 56, fit: BoxFit.cover, cacheWidth: 200)
                                          : Container(width: 56, height: 56, color: const Color(0xFFE5ECF6)),
                                    ),
                                    title: Text(g.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                    subtitle: Text(fmt(g.date), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    trailing: const Icon(Icons.chevron_right),
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    )
                  ],
                ),
              ),
            ),
          );
        },
      );
    }
    return FutureBuilder<(String, String, String)>(
      future: _loadHeader(),
      builder: (context, snap) {
        final name = snap.data?.$1 ?? 'Guest';
        final dateLabel = snap.data?.$2 ?? '';
        final avatarUrl = snap.data?.$3 ?? '';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.muted.withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            SvgPicture.asset('assets/images/logo.svg', width: 20, height: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Hello, ',
                              style: GoogleFonts.poppins(
                                color: AppColors.primary,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              name.endsWith('!') ? name : '$name!',
                              style: GoogleFonts.poppins(
                                color: AppColors.primary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          name == 'Guest' ? 'Have a nice day!' : 'Terakhir login: $dateLabel',
                          style: GoogleFonts.poppins(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  // Notification bell -> open notifications dialog
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => showNotifications(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      child: const Icon(Icons.notifications_none, color: Color(0xFF2D5587)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pushNamed(context, '/account'),
                    child: ClipOval(
                      child: avatarUrl.isNotEmpty
                          ? StableNetworkImage(imageUrl: avatarUrl, width: 40, height: 40, fit: BoxFit.cover, cacheWidth: 160)
                          : const CircleAvatar(radius: 20, backgroundColor: Color(0xFFE2E8F0)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  String tokenLabel(String name) {
    if (name == 'Guest') return 'Guest';
    return 'User';
  }
}

class _NewsCarousel extends StatefulWidget {
  const _NewsCarousel();
  @override
  State<_NewsCarousel> createState() => _NewsCarouselState();
}

class _NewsCarouselState extends State<_NewsCarousel> {
  final PageController _pageController = PageController(viewportFraction: 0.82);
  Timer? _timer;
  int _length = 0;
  int _page = 0;

  void _restartTimer() {
    _timer?.cancel();
    if (_length <= 1) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      _page = (_page + 1) % _length;
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _page,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 220,
      child: FutureBuilder<List<NewsItem>>(
        future: NewsService().getNews(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Gagal memuat berita', style: GoogleFonts.poppins()));
          }
          final items = (snapshot.data ?? const <NewsItem>[]);
          if (items.isEmpty) {
            return Center(child: Text('Belum ada berita', style: GoogleFonts.poppins()));
          }
          final newLen = items.length > 10 ? 10 : items.length;
          if (newLen != _length) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              setState(() {
                _length = newLen;
                _page = 0;
              });
              if (_pageController.hasClients) {
                _pageController.jumpToPage(0);
              }
              _restartTimer();
            });
          }
          return PageView.builder(
            controller: _pageController,
            itemCount: newLen,
            padEnds: false,
            itemBuilder: (context, index) {
              final it = items[index];
              final image = it.imageUrl ?? '';
              final title = it.title;
              String dateLabel = '';
              final d = it.date ?? '';
              if (d.isNotEmpty) {
                final parsed = DateTime.tryParse(d);
                if (parsed != null) {
                  const months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
                  dateLabel = '${parsed.day} ${months[parsed.month-1]} ${parsed.year}';
                } else {
                  dateLabel = d;
                }
              }
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: InkWell(
                  onTap: () => Navigator.pushNamed(context, '/news/detail', arguments: it.id),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: AppColors.muted.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 6))
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        children: [
                          if (image.isNotEmpty)
                            StableNetworkImage(
                              imageUrl: image,
                              height: double.infinity,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              cacheWidth: 700,
                            )
                          else
                            Container(color: const Color(0xFFE5ECF6)),
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color.fromRGBO(25, 45, 95, 0.1),
                                    Color.fromRGBO(25, 45, 95, 0.6),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            right: 12,
                            top: 12,
                            child: Text(
                              dateLabel,
                              style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                                ),
                                const SizedBox(height: 4),
                                if ((it.summary ?? '').isNotEmpty)
                                  Text(
                                    it.summary!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.95), fontSize: 12, fontWeight: FontWeight.w400),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _EventsList extends StatelessWidget {
  const _EventsList();
  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    DateTime? dt = DateTime.tryParse(raw);
    if (dt == null) {
      // Try parsing 'YYYY-MM-DD'
      final parts = raw.split(RegExp(r'[-/]'));
      if (parts.length >= 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          dt = DateTime(y, m, d);
        }
      }
    }
    if (dt == null) return raw;
    const months = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
    return '${dt.day} ${months[dt.month-1]} ${dt.year}';
  }
  (String day, String mon) _datePill(String? raw) {
    final months = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
    DateTime? dt = raw != null ? DateTime.tryParse(raw) : null;
    if (dt == null) {
      return ('--','');
    }
    return (dt.day.toString().padLeft(2,'0'), months[dt.month-1]);
  }
  String _timeOf(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final s = raw.trim();
    // Accept plain time formats from API, e.g. '9:00', '09:00', '9.30', with optional WIB/WITA/WIT suffix
    final plainTime = RegExp(r'^(\d{1,2})[:\.]?(\d{2})?\s*(WIB|WITA|WIT)?$', caseSensitive: false, multiLine: false);
    final m = plainTime.firstMatch(s.replaceAll(' ', ''));
    if (m != null) {
      final hh = m.group(1) ?? '00';
      final mm = m.group(2) ?? '00';
      return '${hh.padLeft(2,'0')}:${mm.padLeft(2,'0')}';
    }
    // Try parsing ISO date-time
    final dt = DateTime.tryParse(s);
    if (dt != null) {
      final hh = dt.hour.toString().padLeft(2,'0');
      final mm = dt.minute.toString().padLeft(2,'0');
      return '$hh:$mm';
    }
    return '';
  }
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<EventItem>>(
      future: EventService().getEvents(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Gagal memuat event', style: GoogleFonts.poppins()));
        }
        final items = (snapshot.data ?? const <EventItem>[]).take(2).toList();
        if (items.isEmpty) {
          return Text('Belum ada event', style: GoogleFonts.poppins());
        }
        Widget eventCard(EventItem ev) => InkWell(
              onTap: () => Navigator.pushNamed(context, '/events/detail', arguments: ev.id),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: AppColors.muted.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 8)),
                    BoxShadow(color: Colors.white.withValues(alpha: 0.6), blurRadius: 6, offset: const Offset(0, -2)),
                  ],
                ),
                child: SizedBox(
                  height: 320, // increased height for richer layout
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        child: SizedBox(
                          height: 140,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: (ev.imageUrl != null && ev.imageUrl!.isNotEmpty)
                                    ? StableNetworkImage(
                                        imageUrl: ev.imageUrl!,
                                        fit: BoxFit.cover,
                                        cacheWidth: 800,
                                      )
                                    : Container(color: const Color(0xFFE5ECF6)),
                              ),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.0),
                                        Colors.black.withValues(alpha: 0.10),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Date pill on top-left
                              Positioned(
                                left: 12,
                                top: 12,
                                child: Builder(builder: (_) {
                                  final (d, m) = _datePill(ev.date);
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF495866),
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 10, offset: const Offset(0,4))],
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(d, style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                                        Text(m, style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.95), fontSize: 12, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                  );
                                }),
                              ),
                              // Event badge on top-right
                              Positioned(
                                right: 12,
                                top: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Text('Event', style: GoogleFonts.poppins(color: const Color(0xFF2D5587), fontWeight: FontWeight.w700, fontSize: 12)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ev.title,
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 18, letterSpacing: 0.2),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            // Chips row
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEAF3FF),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.location_on, size: 16, color: Color(0xFF2D5587)),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text('LOKASI', style: GoogleFonts.poppins(fontSize: 10, color: const Color(0xFF2D5587), fontWeight: FontWeight.w700)),
                                              Text(ev.location ?? '-', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 12, color: AppColors.primary)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEAF3FF),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.schedule, size: 16, color: Color(0xFF2D5587)),
                                      const SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('WAKTU', style: GoogleFonts.poppins(fontSize: 10, color: const Color(0xFF2D5587), fontWeight: FontWeight.w700)),
                                          Text(_timeOf(ev.time ?? ev.date).isEmpty ? '-' : _timeOf(ev.time ?? ev.date), style: GoogleFonts.poppins(fontSize: 12, color: AppColors.primary)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if ((ev.description ?? '').isNotEmpty)
                              Text(
                                ev.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(fontSize: 12, color: AppColors.muted, height: 1.3),
                              ),
                            const Spacer(),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    color: const Color(0xFF495866),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.event, size: 14, color: Colors.white),
                                      const SizedBox(width: 4),
                                      Text(_formatDate(ev.date), style: GoogleFonts.poppins(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                Text('Selengkapnya →', style: GoogleFonts.poppins(color: const Color(0xFF2D5587), fontWeight: FontWeight.w600, fontSize: 12)),
                              ],
                            ),
                          ],
                        ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
        return Column(children: [for (final e in items) eventCard(e)]);
      },
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar();
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavIcon(icon: Icons.home_filled, label: 'Beranda', active: true, onTap: () => Navigator.pushReplacementNamed(context, '/home')),
            _NavIcon(icon: Icons.account_balance_outlined, label: 'Informasi', onTap: () => Navigator.pushNamed(context, '/profile')),
            _NavIcon(icon: Icons.article_outlined, label: 'Berita', onTap: () => Navigator.pushNamed(context, '/news')),
            _NavIcon(icon: Icons.event_outlined, label: 'Event', onTap: () => Navigator.pushNamed(context, '/events')),
            _NavIcon(icon: Icons.photo_library_outlined, label: 'Galeri', onTap: () => Navigator.pushNamed(context, '/gallery')),
          ],
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon; final String label; final bool active; final VoidCallback? onTap;
  const _NavIcon({required this.icon, required this.label, this.active = false, this.onTap});
  @override
  Widget build(BuildContext context) {
    final iconColor = active ? const Color(0xFF495866) : AppColors.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: active ? const Color.fromRGBO(230, 240, 255, 1) : Colors.transparent,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: iconColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title; final VoidCallback? onSeeAll;
  const _SectionTitle({required this.title, this.onSeeAll});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
        if (onSeeAll != null)
          TextButton(onPressed: onSeeAll, child: Text('Lihat Semua', style: GoogleFonts.poppins(color: AppColors.primary))),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow();
  @override
  Widget build(BuildContext context) {
    Widget box({required IconData icon, required String label, required String value}) => _StatBox(icon: icon, label: label, value: value);
    return Row(
      children: [
        Expanded(child: box(icon: Icons.school, label: 'Siswa Aktif', value: '1.180+')),
        const SizedBox(width: 8),
        Expanded(child: box(icon: Icons.apartment, label: 'Jurusan', value: '4')),
        const SizedBox(width: 8),
        Expanded(child: box(icon: Icons.person_pin, label: 'Guru Profesional', value: '100+')),
      ],
    );
  }
}

class _StatBox extends StatefulWidget {
  final IconData icon; final String label; final String value;
  const _StatBox({required this.icon, required this.label, required this.value});
  @override
  State<_StatBox> createState() => _StatBoxState();
}

class _StatBoxState extends State<_StatBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _anim;

  int _target = 0;
  String _suffix = '';

  @override
  void initState() {
    super.initState();
    _parseTarget(widget.value);
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _anim = Tween<double>(begin: 0, end: _target.toDouble()).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  void _parseTarget(String raw) {
    _suffix = raw.trim().endsWith('+') ? '+' : '';
    final digits = raw.replaceAll('.', '').replaceAll(RegExp(r'\D'), '');
    _target = int.tryParse(digits) ?? 0;
  }

  String _formatThousands(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idx = s.length - i - 1;
      buf.write(s[idx]);
      if (i % 3 == 2 && idx != 0) buf.write('.');
    }
    return buf.toString().split('').reversed.join();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 100,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF7D95A7),
            Color(0xFF495866),
          ],
          stops: [0.0, 1.0],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: AppColors.muted.withValues(alpha: 0.18), blurRadius: 18, offset: const Offset(0, 10))],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Center(
            child: AnimatedBuilder(
              animation: _anim,
              builder: (context, _) {
                final current = _anim.value.round();
                return Text(
                  '${_formatThousands(current)}$_suffix',
                  style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(widget.icon, size: 14, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(color: Colors.white)))
            ],
          ),
        ],
      ),
    );
  }
}
