import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/event_service.dart';
// removed auth import as comments/owner checks have been removed
import '../widgets/stable_network_image.dart';
import '../config/api_config.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final _service = EventService();
  late Future<EventItem> _future;
  int _views = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final int id = ModalRoute.of(context)!.settings.arguments as int;
    _future = _service.getEventDetail(id).then((ev) async {
      try {
        final v = await _service.incrementViews(ev.id);
        if (mounted) setState(() { _views = v > 0 ? v : (_views + 1); });
      } catch (_) {}
      return ev;
    });
  }

  String _formatDateLong(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    DateTime? dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    const months = ['Januari','Februari','Maret','April','Mei','Juni','Juli','Agustus','September','Oktober','November','Desember'];
    return '${dt.day} ${months[dt.month-1]} ${dt.year}';
  }

  String _formatTimeWIB(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    final s = raw.trim();
    // Accept plain time formats: '9:00', '09:00', '9.30', '930', with optional timezone suffix
    final plain = RegExp(r'^(\d{1,2})[:\.]?(\d{2})?\s*(WIB|WITA|WIT|AM|PM)?$', caseSensitive: false);
    final m = plain.firstMatch(s.replaceAll(' ', ''));
    if (m != null) {
      final hh = (m.group(1) ?? '00').padLeft(2, '0');
      final mm = (m.group(2) ?? '00').padLeft(2, '0');
      final suf = (m.group(3) ?? '').toUpperCase();
      if (suf == 'AM' || suf == 'PM') {
        return '$hh:$mm $suf';
      }
      return '$hh:$mm WIB';
    }
    DateTime? dt = DateTime.tryParse(s);
    if (dt != null) {
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      return '$hh:$mm WIB';
    }
    return '-';
  }

  String _formatWaktuDisplay(String? dateRaw, String? timeRaw) {
    final t = (timeRaw ?? '').trim();
    if (t.isNotEmpty) {
      final parsed = _formatTimeWIB(t);
      if (parsed != '-' && parsed.trim().isNotEmpty) return parsed;
      // Unknown format -> show original
      return t;
    }
    // No separate time, try from date
    return _formatTimeWIB(dateRaw);
  }

  String _formatCapacity(int? cap) {
    if (cap == null) return '-';
    final s = cap.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      buffer.write(s[s.length - i - 1]);
    }
    final rev = buffer.toString();
    final parts = <String>[];
    for (int i = 0; i < rev.length; i += 3) {
      parts.add(rev.substring(i, (i + 3 > rev.length) ? rev.length : i + 3));
    }
    final withDots = parts.join('.').split('').reversed.join();
    return '$withDots Peserta';
  }

  @override
  void dispose() {
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return FutureBuilder<EventItem>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Event')),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Gagal memuat detail event'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => setState(() {
                      final int id = ModalRoute.of(context)!.settings.arguments as int;
                      _future = _service.getEventDetail(id);
                    }),
                    child: const Text('Coba lagi'),
                  )
                ],
              ),
            ),
          );
        }
        final ev = snapshot.data!;
        final bottomPad = MediaQuery.of(context).viewPadding.bottom + 24;
        return Scaffold(
          body: Stack(
            children: [
              // Scrollable content
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, 160, 16, bottomPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: (ev.imageUrl ?? '').isNotEmpty
                            ? StableNetworkImage(imageUrl: ev.imageUrl!, fit: BoxFit.cover)
                            : Container(color: const Color(0xFFE5ECF6)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      ev.title,
                      style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      (ev.date ?? '-'),
                      style: GoogleFonts.poppins(color: AppColors.primaryAccent, fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    if ((ev.location ?? '').isNotEmpty)
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 18, color: AppColors.primaryAccent),
                          const SizedBox(width: 6),
                          Expanded(child: Text(ev.location!, style: GoogleFonts.poppins(color: AppColors.primaryAccent))),
                        ],
                      ),
                    const SizedBox(height: 16),
                    Text('Deskripsi', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                    const SizedBox(height: 6),
                    Text(ev.description ?? '-', style: GoogleFonts.poppins(color: AppColors.muted, height: 1.6)),

                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.share_outlined, color: AppColors.primaryAccent),
                        const SizedBox(width: 8),
                        Text('Bagikan Event', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 16)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text('Bagikan event ini dengan teman dan keluarga Anda!', style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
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
                              final link = '${ApiConfig.baseUrl}${ApiConfig.eventDetailPath}/${ev.id}';
                              await Clipboard.setData(ClipboardData(text: link));
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Link event disalin. Tempel di Facebook untuk membagikan.')));
                            },
                            icon: const Icon(Icons.facebook, size: 18, color: Colors.white),
                            label: Text('Facebook', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1877F2), padding: const EdgeInsets.symmetric(horizontal: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
                          ),
                        ),
                        SizedBox(
                          height: 40,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final ctx = context;
                              final link = '${ApiConfig.baseUrl}${ApiConfig.eventDetailPath}/${ev.id}';
                              await Clipboard.setData(ClipboardData(text: link));
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Link event disalin. Tempel di WhatsApp untuk membagikan.')));
                            },
                            icon: const Icon(Icons.chat_bubble_outline, size: 18, color: Colors.white),
                            label: Text('WhatsApp', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366), padding: const EdgeInsets.symmetric(horizontal: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
                          ),
                        ),
                        SizedBox(
                          height: 40,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final ctx = context;
                              final link = '${ApiConfig.baseUrl}${ApiConfig.eventDetailPath}/${ev.id}';
                              await Clipboard.setData(ClipboardData(text: link));
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Link event disalin ke clipboard.')));
                            },
                            icon: const Icon(Icons.link, size: 18, color: Colors.white),
                            label: Text('Salin Link', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1F2937), padding: const EdgeInsets.symmetric(horizontal: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, 12))],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Informasi Event', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 16)),
                            const SizedBox(height: 12),
                            Row(children: [
                              const Icon(Icons.event_outlined, color: AppColors.primaryAccent),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Tanggal', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                Text(_formatDateLong(ev.date), style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
                              ])),
                            ]),
                            const SizedBox(height: 12),
                            Row(children: [
                              const Icon(Icons.schedule, color: AppColors.primaryAccent),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Waktu', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                Text(_formatWaktuDisplay(ev.date, ev.time), style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
                              ])),
                            ]),
                            const SizedBox(height: 12),
                            Row(children: [
                              const Icon(Icons.place_outlined, color: AppColors.primaryAccent),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Lokasi', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                Text((ev.location ?? '-'), style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
                              ])),
                            ]),
                            const SizedBox(height: 12),
                            Row(children: [
                              const Icon(Icons.confirmation_number_outlined, color: AppColors.primaryAccent),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Tiket', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                Text((ev.ticket ?? '-'), style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
                              ])),
                            ]),
                            const SizedBox(height: 12),
                            Row(children: [
                              const Icon(Icons.groups_2_outlined, color: AppColors.primaryAccent),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('Kapasitas', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                                Text(_formatCapacity(ev.capacity), style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
                              ])),
                            ]),
                            const SizedBox(height: 16),
                            const Divider(),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  DateTime? startLocal = DateTime.tryParse((ev.time ?? '').trim().isNotEmpty ? ev.time!.trim() : (ev.date ?? ''));
                                  startLocal ??= DateTime.tryParse(ev.date ?? '');
                                  startLocal ??= DateTime.now();
                                  final endLocal = startLocal.add(const Duration(hours: 1));
                                  String two(int n) => n.toString().padLeft(2, '0');
                                  String fmt(DateTime d) {
                                    final u = d.toUtc();
                                    return '${u.year.toString().padLeft(4, '0')}${two(u.month)}${two(u.day)}T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
                                  }
                                  final startStr = fmt(startLocal);
                                  final endStr = fmt(endLocal);
                                  final title = Uri.encodeComponent(ev.title);
                                  final details = Uri.encodeComponent(ev.description ?? '');
                                  final location = Uri.encodeComponent(ev.location ?? '');
                                  final url = 'https://calendar.google.com/calendar/render?action=TEMPLATE&text=$title&dates=$startStr/$endStr&details=$details&location=$location';
                                  final uri = Uri.parse(url);
                                  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
                                  if (!ok) {
                                    await Clipboard.setData(ClipboardData(text: url));
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link Google Calendar disalin karena tidak bisa dibuka otomatis.')));
                                  }
                                },
                                icon: const Icon(Icons.calendar_month),
                                label: Text('Tambah ke Google Calendar', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF495866),
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),

                    // comments feature removed
                  ],
                ),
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

              // Top bar (back on left + title truly centered)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8.0, left: 8, right: 8),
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
                                onTap: () => Navigator.of(context).pop(),
                                child: const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: Icon(Icons.arrow_back, color: Colors.white),
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Text(
                              'Event',
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                            ),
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
