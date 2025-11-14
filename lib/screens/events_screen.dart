import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/event_service.dart';
import '../widgets/stable_network_image.dart';
import '../theme/app_theme.dart';

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  DateTime? _filterDate;
  late Future<List<EventItem>> _eventsFuture;
  final _service = EventService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _eventsFuture = _service.getEvents();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _eventsFuture = _service.getEvents());
    await _eventsFuture;
  }

  List<EventItem> _filterEvents(List<EventItem> items) {
    var filtered = items;
    
    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((item) =>
        item.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        (item.description ?? '').toLowerCase().contains(_searchQuery.toLowerCase()) ||
        (item.location ?? '').toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }
    
    // Filter by date
    if (_filterDate != null) {
      filtered = filtered.where((e) => 
        (e.date ?? '').startsWith(_filterDate!.toIso8601String().substring(0, 10))
      ).toList();
    }
    
    return filtered;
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
          hintText: 'Cari event...',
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
          // Main list content
          FutureBuilder<List<EventItem>>(
        future: _eventsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
              itemCount: 5, // search bar + 4 skeletons
              separatorBuilder: (_, __) => const SizedBox(height: 24),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildSearchBar();
                }
                return _EventSkeleton();
              },
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Gagal memuat event'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => setState(() => _eventsFuture = _service.getEvents()),
                    child: const Text('Coba lagi'),
                  )
                ],
              ),
            );
          }
          final allItems = snapshot.data ?? const [];
          final filteredItems = _filterEvents(allItems);
          
          if (allItems.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
                children: [
                  _buildSearchBar(),
                  const SizedBox(height: 120),
                  const Icon(Icons.event_note, size: 48, color: Colors.grey),
                  const SizedBox(height: 8),
                  const Center(child: Text('Belum ada event')),
                  const SizedBox(height: 120),
                ],
              ),
            );
          }
          
          if (filteredItems.isEmpty && (_searchQuery.isNotEmpty || _filterDate != null)) {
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
                  const Center(child: Text('Tidak ada event yang ditemukan')),
                  const SizedBox(height: 120),
                ],
              ),
            );
          }
          
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
              itemCount: 1 + filteredItems.length, // search bar + items
              separatorBuilder: (_, __) => const SizedBox(height: 24),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildSearchBar();
                }
                final ev = filteredItems[index - 1];
                return _HomeStyleEventCard(
                  event: ev,
                  onTap: () => Navigator.pushNamed(context, '/events/detail', arguments: ev.id),
                );
              },
            ),
          );
        },
      ),
      // Fixed header elements on top
      // Gradient header (same as News)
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
      // Centered title (visually balanced with right filter button)
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 12, left: 8, right: 8),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  const SizedBox(width: 48), // balance left
                  Expanded(
                    child: Center(
                      child: Text(
                        'Event',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48), // balance right (filter button overlays separately)
                ],
              ),
            ),
          ),
        ),
      ),
      // Filter button (right)
      Positioned(
        right: 16,
        top: 12,
        child: SafeArea(
          child: Material(
            color: Colors.white.withValues(alpha: 0.15),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  firstDate: DateTime(now.year - 2),
                  lastDate: DateTime(now.year + 2),
                  initialDate: _filterDate ?? now,
                );
                if (picked != null) {
                  setState(() => _filterDate = picked);
                }
              },
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(Icons.filter_alt_outlined, color: Colors.white),
              ),
            ),
          ),
        ),
      ),
        ],
      ),
      bottomNavigationBar: const _BottomNavBarEvents(),
    );
  }
}

class _HomeStyleEventCard extends StatelessWidget {
  final EventItem event;
  final VoidCallback onTap;

  const _HomeStyleEventCard({
    required this.event,
    required this.onTap,
  });

  (String, String) _datePill(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return ('--', '---');
    DateTime? dt = DateTime.tryParse(dateStr);
    if (dt == null) return ('--', '---');
    const months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return (dt.day.toString(), months[dt.month-1]);
  }

  String _timeOf(String? raw) {
    if (raw == null) return '';
    final v = raw.trim();
    if (v.isEmpty) return '';
    // If it's a pure time like '07:00' or '7:00' or '07:00:00'
    final timeOnly = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?');
    final m = timeOnly.firstMatch(v);
    if (m != null) {
      final hh = m.group(1)!.padLeft(2, '0');
      final mm = m.group(2)!;
      return '$hh:$mm WIB';
    }
    // Try parse full datetime
    final dt = DateTime.tryParse(v);
    if (dt != null) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh:$mm WIB';
    }
    // Fallback: if it contains digits:digits somewhere
    final anyTime = RegExp(r'(\d{1,2}):(\d{2})');
    final m2 = anyTime.firstMatch(v);
    if (m2 != null) {
      final hh = m2.group(1)!.padLeft(2, '0');
      final mm = m2.group(2)!;
      return '$hh:$mm WIB';
    }
    return '';
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    DateTime? dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    const months = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return '${dt.day} ${months[dt.month-1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: AppColors.muted.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 8)),
            BoxShadow(color: Colors.white.withValues(alpha: 0.6), blurRadius: 6, offset: const Offset(0, -2)),
          ],
        ),
        child: SizedBox(
          height: 320,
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
                        child: (event.imageUrl != null && event.imageUrl!.isNotEmpty)
                            ? StableNetworkImage(
                                imageUrl: event.imageUrl!,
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
                          final (d, m) = _datePill(event.date);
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
                        event.title,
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
                                        Text(event.location ?? '-', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 12, color: AppColors.primary)),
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
                                    Text(_timeOf(event.time ?? event.date).isEmpty ? '-' : _timeOf(event.time ?? event.date), style: GoogleFonts.poppins(fontSize: 12, color: AppColors.primary)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if ((event.description ?? '').isNotEmpty)
                        Text(
                          event.description!,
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
                                Text(_formatDate(event.date), style: GoogleFonts.poppins(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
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
  }
}

class _BottomNavBarEvents extends StatelessWidget {
  const _BottomNavBarEvents();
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
              _NavIcon(icon: Icons.event_outlined, label: 'Event', active: true),
              _NavIcon(icon: Icons.photo_library_outlined, label: 'Galeri', onTap: () => Navigator.pushNamed(context, '/gallery')),
            ],
          ),
        ),
      ),
    );
  }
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

class _EventSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 320,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: AppColors.muted.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Container(height: 140, color: const Color(0xFFF2F5FA)),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(height: 20, width: 200, color: const Color(0xFFF2F5FA)),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: Container(height: 40, color: const Color(0xFFF2F5FA))),
                const SizedBox(width: 10),
                Container(height: 40, width: 80, color: const Color(0xFFF2F5FA)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(height: 14, width: 260, color: const Color(0xFFF2F5FA)),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(height: 24, width: 100, color: const Color(0xFFF2F5FA)),
                const Spacer(),
                Container(height: 14, width: 80, color: const Color(0xFFF2F5FA)),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
