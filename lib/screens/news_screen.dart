import 'package:flutter/material.dart';
import '../services/news_service.dart';
import '../widgets/stable_network_image.dart';
import '../theme/app_theme.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/event_service.dart';
import '../services/gallery_service.dart';

class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NavIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;

  const _NavIcon({required this.icon, required this.label, this.onTap, this.active = false});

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

class _BottomNavBarNews extends StatelessWidget {
  const _BottomNavBarNews();
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavIcon(icon: Icons.home_filled, label: 'Beranda', onTap: () => Navigator.pushReplacementNamed(context, '/home')),
              _NavIcon(icon: Icons.account_balance_outlined, label: 'Informasi', onTap: () => Navigator.pushNamed(context, '/profile')),
              _NavIcon(icon: Icons.article_outlined, label: 'Berita', active: true),
              _NavIcon(icon: Icons.event_outlined, label: 'Event', onTap: () => Navigator.pushNamed(context, '/events')),
              _NavIcon(icon: Icons.photo_library_outlined, label: 'Galeri', onTap: () => Navigator.pushNamed(context, '/gallery')),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewsScreenState extends State<NewsScreen> {
  final _service = NewsService();
  late Future<List<NewsItem>> _future;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _future = _service.getNews();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _service.getNews();
    });
    await _future;
  }

  List<NewsItem> _filterNews(List<NewsItem> items) {
    if (_searchQuery.isEmpty) return items;
    return items.where((item) =>
      item.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
      (item.summary ?? '').toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        decoration: InputDecoration(
          hintText: 'Cari berita...',
          hintStyle: TextStyle(color: Colors.grey[500]),
          prefixIcon: Icon(Icons.search, color: Colors.grey[500]),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear, color: Colors.grey[500]),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Future<void> showNotifications(BuildContext context) async {
    String fmt(String? raw) {
      if (raw == null || raw.isEmpty) return '-';
      DateTime? dt = DateTime.tryParse(raw);
      if (dt == null) return raw;
      const months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    }
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      children: [
                        Text(
                          'Notifikasi',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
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
                            if (items.isEmpty) {
                              return const Center(child: Text('Belum ada berita'));
                            }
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
                                        ? StableNetworkImage(
                                            imageUrl: n.imageUrl!,
                                            width: 56,
                                            height: 56,
                                            fit: BoxFit.cover,
                                            cacheWidth: 200,
                                          )
                                        : Container(width: 56, height: 56, color: const Color(0xFFE5ECF6)),
                                  ),
                                  title: Text(
                                    n.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary),
                                  ),
                                  subtitle: Text(
                                    '${fmt(n.date)}\n${(n.summary ?? '').trim()}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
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
                            if (items.isEmpty) {
                              return const Center(child: Text('Belum ada event'));
                            }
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
                                        ? StableNetworkImage(
                                            imageUrl: e.imageUrl!,
                                            width: 56,
                                            height: 56,
                                            fit: BoxFit.cover,
                                            cacheWidth: 200,
                                          )
                                        : Container(width: 56, height: 56, color: const Color(0xFFE5ECF6)),
                                  ),
                                  title: Text(
                                    e.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary),
                                  ),
                                  subtitle: Text(
                                    '${fmt(e.date)}  •  ${_timeOf(e.time ?? e.date).isEmpty ? '-' : _timeOf(e.time ?? e.date)}\n${(e.description ?? '').trim()}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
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
                            if (items.isEmpty) {
                              return const Center(child: Text('Belum ada galeri'));
                            }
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
                                        ? StableNetworkImage(
                                            imageUrl: g.imageUrl,
                                            width: 56,
                                            height: 56,
                                            fit: BoxFit.cover,
                                            cacheWidth: 200,
                                          )
                                        : Container(width: 56, height: 56, color: const Color(0xFFE5ECF6)),
                                  ),
                                  title: Text(
                                    g.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary),
                                  ),
                                  subtitle: Text(
                                    fmt(g.date),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: const Icon(Icons.chevron_right),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Main list content
          FutureBuilder<List<NewsItem>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
                  itemCount: 2 + 4, // search bar + header + skeletons
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildSearchBar();
                    }
                    if (index == 1) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: _NewsHeader(),
                      );
                    }
                    return const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: _SkeletonCard(),
                    );
                  },
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Gagal memuat berita'),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => setState(() => _future = _service.getNews()),
                        child: const Text('Coba lagi'),
                      )
                    ],
                  ),
                );
              }
              final allItems = snapshot.data ?? const [];
              final filteredItems = _filterNews(allItems);
              
              if (allItems.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
                    children: [
                      _buildSearchBar(),
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: _NewsHeader(),
                      ),
                      const SizedBox(height: 32),
                      const Icon(Icons.article_outlined, size: 48, color: Colors.grey),
                      const SizedBox(height: 8),
                      const Center(child: Text('Belum ada berita')),
                      const SizedBox(height: 120),
                    ],
                  ),
                );
              }
              
              if (filteredItems.isEmpty && _searchQuery.isNotEmpty) {
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
                    children: [
                      _buildSearchBar(),
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: _NewsHeader(),
                      ),
                      const SizedBox(height: 32),
                      const Icon(Icons.search_off, size: 48, color: Colors.grey),
                      const SizedBox(height: 8),
                      const Center(child: Text('Tidak ada berita yang ditemukan')),
                      const SizedBox(height: 120),
                    ],
                  ),
                );
              }
              
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
                  itemCount: 2 + filteredItems.length, // search bar + header + items
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildSearchBar();
                    }
                    if (index == 1) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: _NewsHeader(),
                      );
                    }
                    final n = filteredItems[index - 2];
                    return Padding(
                      padding: EdgeInsets.only(top: index == 1 ? 16 : 16),
                      child: _NewsCard(
                        title: n.title,
                        subtitle: n.summary ?? '',
                        date: _formatDate(n.date ?? ''),
                        imageUrl: n.imageUrl,
                        onTap: () => Navigator.pushNamed(context, '/news/detail', arguments: n.id),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          // Fixed header elements on top
          // Gradient header (same as Profile)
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
          // Centered title using symmetric spacers (visually perfect center)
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
                      const SizedBox(width: 48),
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
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const _BottomNavBarNews(),
    );
  }
  
  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    DateTime? dt = DateTime.tryParse(raw);
    if (dt == null) {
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

  String _timeOf(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final s = raw.trim();
    final plain = RegExp(r'^(\d{1,2})[:\.]?(\d{2})?\s*(WIB|WITA|WIT)?$', caseSensitive: false);
    final m = plain.firstMatch(s.replaceAll(' ', ''));
    if (m != null) {
      final hh = (m.group(1) ?? '00').padLeft(2, '0');
      final mm = (m.group(2) ?? '00').padLeft(2, '0');
      return '$hh:$mm WIB';
    }
    final dt = DateTime.tryParse(s);
    if (dt != null) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh:$mm WIB';
    }
    return '';
  }
}

class _NewsCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String date;
  final String? imageUrl;
  final VoidCallback onTap;

  const _NewsCard({
    required this.title,
    required this.subtitle,
    required this.date,
    required this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.muted.withValues(alpha: 0.12),
              blurRadius: 15,
              offset: const Offset(0, 8),
              spreadRadius: 1,
            ),
            BoxShadow(
              color: AppColors.muted.withValues(alpha: 0.06),
              blurRadius: 25,
              offset: const Offset(0, 12),
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              child: _HeroImage(imageUrl: imageUrl),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (subtitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodySmall?.color),
                ),
              ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_outlined, size: 14, color: theme.hintColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      date,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: theme.hintColor),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  final String? imageUrl;
  const _HeroImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            StableNetworkImage(
              imageUrl: imageUrl!,
              fit: BoxFit.cover,
            )
          else
            Container(color: const Color(0xFFE5ECF6)),
          // subtle gradient overlay for readability
          const _BottomGradient(),
          // Badge
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text('Berita', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewsHeader extends StatelessWidget {
  const _NewsHeader();
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFFEAF3FF), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.article_outlined, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Berita SMKN 4 Bogor', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 18)),
                SizedBox(height: 2),
                Text('Update terbaru & informasi sekolah', style: TextStyle(color: AppColors.primaryAccent)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomGradient extends StatelessWidget {
  const _BottomGradient();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.04),
            Colors.black.withValues(alpha: 0.10),
          ],
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(color: const Color(0xFFF2F5FA)),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(height: 16, width: 200, color: const Color(0xFFF2F5FA)),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(height: 14, width: 260, color: const Color(0xFFF2F5FA)),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}
