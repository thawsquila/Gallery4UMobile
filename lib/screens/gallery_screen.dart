import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/gallery_service.dart';
import '../widgets/stable_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryRow extends StatefulWidget {
  final GalleryItem item;
  final VoidCallback? onUpdated;
  const _GalleryRow({required this.item, this.onUpdated});

  @override
  State<_GalleryRow> createState() => _GalleryRowState();
}

class _GalleryRowState extends State<_GalleryRow> {
  late int _displayLikes;
  late bool _displayLiked;
  late int _displayComments;

  @override
  void initState() {
    super.initState();
    _displayLikes = widget.item.likes;
    _displayLiked = widget.item.liked;
    _displayComments = widget.item.comments;
    _loadCachedData();
  }

  Future<void> _loadCachedData() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final likeCountKey = 'gallery_like_count_${widget.item.id}';
      final likedKey = 'gallery_like_${widget.item.id}';
      final commentCountKey = 'gallery_comment_count_${widget.item.id}';
      
      if (sp.containsKey(likeCountKey) || sp.containsKey(likedKey) || sp.containsKey(commentCountKey)) {
        if (mounted) {
          setState(() {
            if (sp.containsKey(likeCountKey)) {
              _displayLikes = sp.getInt(likeCountKey) ?? widget.item.likes;
            }
            if (sp.containsKey(likedKey)) {
              _displayLiked = sp.getBool(likedKey) ?? widget.item.liked;
            }
            if (sp.containsKey(commentCountKey)) {
              _displayComments = sp.getInt(commentCountKey) ?? widget.item.comments;
            }
          });
        }
      }
    } catch (_) {}
  }

  String _formatDate(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return '';
    DateTime? dt = DateTime.tryParse(v);
    if (dt == null) return v;
    const months = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
    return '${dt.day} ${months[dt.month-1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final result = await Navigator.pushNamed(
          context,
          '/gallery/detail',
          arguments: widget.item.id,
        );
        if (result is Map && result['updated'] == true) {
          // Reload cached data after returning from detail
          await _loadCachedData();
          widget.onUpdated?.call();
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: AppColors.muted.withValues(alpha: 0.12), blurRadius: 14, offset: const Offset(0, 8))],
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 120,
                  height: 80,
                  child: widget.item.imageUrl.isNotEmpty
                      ? StableNetworkImage(imageUrl: widget.item.imageUrl, fit: BoxFit.cover, cacheWidth: 500)
                      : Container(color: const Color(0xFFE5ECF6)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                    const SizedBox(height: 4),
                    Text(_formatDate(widget.item.date), style: const TextStyle(color: AppColors.primaryAccent, fontSize: 12)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.remove_red_eye, size: 14, color: Color(0xFF6B7AA1)),
                        const SizedBox(width: 4),
                        Text('${widget.item.views}', style: const TextStyle(color: Color(0xFF6B7AA1), fontSize: 12)),
                        const SizedBox(width: 12),
                        Icon(_displayLiked ? Icons.favorite : Icons.favorite_border, size: 14, color: _displayLiked ? const Color(0xFFE91E63) : const Color(0xFF6B7AA1)),
                        const SizedBox(width: 4),
                        Text('$_displayLikes', style: const TextStyle(color: Color(0xFF6B7AA1), fontSize: 12)),
                        const SizedBox(width: 12),
                        const Icon(Icons.chat_bubble_outline, size: 14, color: Color(0xFF6B7AA1)),
                        const SizedBox(width: 4),
                        Text('$_displayComments', style: const TextStyle(color: Color(0xFF6B7AA1), fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GalleryScreenState extends State<GalleryScreen> {
  final GalleryService _galleryService = GalleryService();
  late Future<List<GalleryItem>> _galleryItems;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategory; // null = semua
  bool _isGrid = true;
  
  @override
  void initState() {
    super.initState();
    _galleryItems = _galleryService.getGalleryItems();
  }

  Widget _buildViewToggle() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          const Spacer(),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _isGrid = !_isGrid),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: Row(
                children: [
                  Icon(_isGrid ? Icons.grid_view_rounded : Icons.view_list_rounded, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(_isGrid ? 'Grid' : 'List', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _galleryItems = _galleryService.getGalleryItems();
    });
    await _galleryItems;
  }

  List<GalleryItem> _filterGallery(List<GalleryItem> items) {
    final q = _searchQuery.toLowerCase();
    return items.where((item) {
      final matchesQuery = q.isEmpty || item.title.toLowerCase().contains(q);
      final cat = item.category.trim();
      final matchesCat = _selectedCategory == null || _selectedCategory == 'Semua' || (cat.isNotEmpty && cat.toLowerCase() == _selectedCategory!.toLowerCase());
      return matchesQuery && matchesCat;
    }).toList();
  }

  Widget _buildCategoryChips(List<GalleryItem> items) {
    final set = <String>{};
    for (final it in items) {
      final c = it.category.trim();
      if (c.isNotEmpty) set.add(c);
    }
    final cats = ['Semua', ...set.toList()..sort((a,b)=>a.toLowerCase().compareTo(b.toLowerCase()))];
    if (cats.length <= 1) return const SizedBox.shrink();
    final active = _selectedCategory ?? 'Semua';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.filter_list_rounded, size: 18, color: AppColors.primary),
                  SizedBox(width: 6),
                  Text('Kategori', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
                ],
              ),
            );
          }
          final c = cats[index - 1];
          final isSelected = active == c;
          final bg = isSelected ? const Color(0xFF495866) : const Color(0xFFEAF3FF);
          final fg = isSelected ? Colors.white : AppColors.primary;
          return ChoiceChip(
            label: Text(c, style: TextStyle(color: fg, fontWeight: FontWeight.w600)),
            selected: isSelected,
            onSelected: (_) {
              setState(() { _selectedCategory = c == 'Semua' ? null : c; });
            },
            backgroundColor: bg,
            selectedColor: bg,
            showCheckmark: false,
            elevation: isSelected ? 2 : 0,
            pressElevation: 0,
            shape: StadiumBorder(side: BorderSide(color: isSelected ? Colors.transparent : const Color(0xFFD8E6FF))),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: cats.length + 1,
      ),
    );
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
          hintText: 'Cari galeri...',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Main grid content
          FutureBuilder<List<GalleryItem>>(
        future: _galleryItems,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(0, 160, 0, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSearchBar(),
                        _buildCategoryChips(const []),
                        _buildViewToggle(),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.8,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, __) => const _GallerySkeleton(),
                      childCount: 6,
                    ),
                  ),
                ),
              ],
            );
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Gagal memuat data galeri'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _galleryItems = _galleryService.getGalleryItems();
                      });
                    },
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
                children: [
                  _buildSearchBar(),
                  const SizedBox(height: 120),
                  const Icon(Icons.photo_library_outlined, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  const Center(child: Text('Tidak ada data galeri')),
                  const SizedBox(height: 120),
                ],
              ),
            );
          }
          
          final allItems = snapshot.data!;
          final filteredItems = _filterGallery(allItems);
          
          if (filteredItems.isEmpty && _searchQuery.isNotEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
                children: [
                  _buildSearchBar(),
                  const SizedBox(height: 120),
                  const Icon(Icons.search_off, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  const Center(child: Text('Tidak ada galeri yang ditemukan')),
                  const SizedBox(height: 120),
                ],
              ),
            );
          }
          
          return RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(0, 160, 0, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSearchBar(),
                        _buildCategoryChips(allItems),
                        _buildViewToggle(),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  sliver: _isGrid
                      ? SliverGrid(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.8,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _GalleryCard(
                              item: filteredItems[index],
                              onUpdated: () {
                                setState(() {
                                  _galleryItems = _galleryService.getGalleryItems();
                                });
                              },
                            ),
                            childCount: filteredItems.length,
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _GalleryRow(
                                item: filteredItems[index],
                                onUpdated: () {
                                  setState(() {
                                    _galleryItems = _galleryService.getGalleryItems();
                                  });
                                },
                              ),
                            ),
                            childCount: filteredItems.length,
                          ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
      // Fixed header elements on top
      // Gradient header (same as Event)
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
      // Centered title
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SizedBox(
              height: 48,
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
          ),
        ),
      ),
        ],
      ),
      bottomNavigationBar: const _BottomNavBarGallery(),
    );
  }
}

class _BottomNavBarGallery extends StatelessWidget {
  const _BottomNavBarGallery();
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
              _NavIcon(icon: Icons.article_outlined, label: 'Berita', onTap: () => Navigator.pushNamed(context, '/news')),
              _NavIcon(icon: Icons.event_outlined, label: 'Event', onTap: () => Navigator.pushNamed(context, '/events')),
              _NavIcon(icon: Icons.photo_library_outlined, label: 'Galeri', active: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  final IconData icon; final String label; final VoidCallback? onTap; final bool active;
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

class _GalleryCard extends StatefulWidget {
  final GalleryItem item;
  final VoidCallback? onUpdated;
  const _GalleryCard({required this.item, this.onUpdated});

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
    _displayLikes = widget.item.likes;
    _displayLiked = widget.item.liked;
    _displayComments = widget.item.comments;
    _loadCachedData();
  }

  Future<void> _loadCachedData() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final likeCountKey = 'gallery_like_count_${widget.item.id}';
      final likedKey = 'gallery_like_${widget.item.id}';
      final commentCountKey = 'gallery_comment_count_${widget.item.id}';
      
      if (sp.containsKey(likeCountKey) || sp.containsKey(likedKey) || sp.containsKey(commentCountKey)) {
        if (mounted) {
          setState(() {
            if (sp.containsKey(likeCountKey)) {
              _displayLikes = sp.getInt(likeCountKey) ?? widget.item.likes;
            }
            if (sp.containsKey(likedKey)) {
              _displayLiked = sp.getBool(likedKey) ?? widget.item.liked;
            }
            if (sp.containsKey(commentCountKey)) {
              _displayComments = sp.getInt(commentCountKey) ?? widget.item.comments;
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
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.pushNamed(
          context,
          '/gallery/detail',
          arguments: widget.item.id,
        );
        if (result is Map && result['updated'] == true) {
          await _loadCachedData();
          widget.onUpdated?.call();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.muted.withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: widget.item.imageUrl.isNotEmpty
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          StableNetworkImage(
                            imageUrl: widget.item.imageUrl,
                            fit: BoxFit.cover,
                            width: double.infinity,
                            cacheWidth: 400,
                          ),
                          // subtle gradient bottom for readability
                          Positioned.fill(
                            child: DecoratedBox(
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
                            ),
                          ),
                        ],
                      )
                    : Container(color: const Color(0xFFE5ECF6)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.item.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(_formatDate(widget.item.date), style: const TextStyle(color: Color(0xFF6B7AA1), fontSize: 12)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.remove_red_eye, size: 14, color: Color(0xFF6B7AA1)),
                      const SizedBox(width: 4),
                      Text('${widget.item.views}', style: const TextStyle(color: Color(0xFF6B7AA1), fontSize: 12)),
                      const SizedBox(width: 12),
                      Icon(_displayLiked ? Icons.favorite : Icons.favorite_border, size: 14, color: _displayLiked ? const Color(0xFFE91E63) : const Color(0xFF6B7AA1)),
                      const SizedBox(width: 4),
                      Text('$_displayLikes', style: const TextStyle(color: Color(0xFF6B7AA1), fontSize: 12)),
                      const SizedBox(width: 12),
                      const Icon(Icons.chat_bubble_outline, size: 14, color: Color(0xFF6B7AA1)),
                      const SizedBox(width: 4),
                      Text('$_displayComments', style: const TextStyle(color: Color(0xFF6B7AA1), fontSize: 12)),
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

class _GallerySkeleton extends StatelessWidget {
  const _GallerySkeleton();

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
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Container(color: const Color(0xFFF2F5FA)),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(height: 16, width: 120, color: const Color(0xFFF2F5FA)),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(height: 14, width: 160, color: const Color(0xFFF2F5FA)),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
