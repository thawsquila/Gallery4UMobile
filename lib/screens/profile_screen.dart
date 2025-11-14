import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/stable_network_image.dart';
import '../services/teacher_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            height: 220,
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
          // Main content
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
            children: [
              const SizedBox(height: 120),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, 12)),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF3FF),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Text('Sambutan Kepala Sekolah', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(height: 16),
                      ClipOval(
                        child: Image.asset(
                          'assets/images/kepalasekolah.JPG',
                          width: 88,
                          height: 88,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const CircleAvatar(
                            radius: 44,
                            backgroundColor: Color(0xFFE5ECF6),
                            child: Icon(Icons.person, color: AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text('Kepala Sekolah', style: TextStyle(color: AppColors.primaryAccent)),
                      const SizedBox(height: 6),
                      const Text(
                        'Selamat datang di SMKN 4 Bogor. Kami berkomitmen untuk memberikan pendidikan terbaik yang mempersiapkan siswa menghadapi tantangan masa depan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(height: 1.45, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, 12)),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.flag_outlined, color: AppColors.primary),
                          SizedBox(width: 8),
                          Text('Visi & Misi', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text('Visi', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryAccent)),
                      const SizedBox(height: 6),
                      const Text(
                        'Menjadi SMK unggul yang menghasilkan lulusan berkarakter, kompeten, dan berdaya saing global di era digital.',
                        style: TextStyle(color: AppColors.primary, height: 1.5),
                      ),
                      const SizedBox(height: 16),
                      const Text('Misi', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryAccent)),
                      const SizedBox(height: 6),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          SizedBox(height: 2),
                          _MisiItem(text: 'Menyelenggarakan pendidikan berkualitas tinggi'),
                          _MisiItem(text: 'Mengembangkan karakter dan soft skills siswa'),
                          _MisiItem(text: 'Membangun kemitraan dengan industri'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Teachers section
              const _TeachersSection(),
              const SizedBox(height: 16),
              
            ],
          ),
          // Fixed header title (match News)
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
                            'Profil Sekolah',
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

          // Bottom navigation bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: const _BottomNavBarProfile(),
          ),
        ],
      ),
    );
  }
}

class _TeachersSection extends StatefulWidget {
  const _TeachersSection();
  @override
  State<_TeachersSection> createState() => _TeachersSectionState();
}

class _TeachersSectionState extends State<_TeachersSection> {
  final _svc = TeacherService();
  final TextEditingController _search = TextEditingController();
  String _q = '';
  Future<List<TeacherItem>>? _future;

  @override
  void initState() {
    super.initState();
    _future = _svc.getTeachers();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, 12)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.school, color: AppColors.primaryAccent),
                const SizedBox(width: 8),
                Text('Daftar Guru', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 18)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Cari guru (nama/mapel)...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary)),
              ),
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<TeacherItem>>(
              future: _future ?? _svc.getTeachers(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 24), child: CircularProgressIndicator()));
                }
                final itemsRaw = snap.data ?? const <TeacherItem>[];
                final q = _q.trim().toLowerCase();
                final items = q.isEmpty
                    ? itemsRaw
                    : itemsRaw
                        .where((t) => t.name.toLowerCase().contains(q) || t.subject.toLowerCase().contains(q))
                        .toList();
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Tidak ada guru yang cocok', style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 16),
                  itemBuilder: (context, i) {
                    final t = items[i];
                    Widget avatar;
                    if (t.photoUrl.isNotEmpty) {
                      avatar = ClipOval(child: StableNetworkImage(imageUrl: t.photoUrl, width: 48, height: 48, fit: BoxFit.cover, cacheWidth: 160));
                    } else {
                      avatar = const CircleAvatar(radius: 24, backgroundColor: Color(0xFFE5ECF6), child: Icon(Icons.person, color: AppColors.primary));
                    }
                    return Row(
                      children: [
                        avatar,
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.name, style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary)),
                              const SizedBox(height: 2),
                              Text(t.subject.isEmpty ? 'Guru Kejuruan' : t.subject, style: GoogleFonts.poppins(color: AppColors.primaryAccent, fontSize: 12)),
                              if (t.email.isNotEmpty) Text(t.email, style: GoogleFonts.poppins(color: AppColors.primaryAccent, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MisiItem extends StatelessWidget {
  final String text;
  const _MisiItem({required this.text});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.primary, height: 1.45))),
        ],
      ),
    );
  }
}
class _BottomNavBarProfile extends StatelessWidget {
  const _BottomNavBarProfile();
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
              _NavIcon(icon: Icons.account_balance_outlined, label: 'Informasi', active: true),
              _NavIcon(icon: Icons.article_outlined, label: 'Berita', onTap: () => Navigator.pushNamed(context, '/news')),
              _NavIcon(icon: Icons.event_outlined, label: 'Event', onTap: () => Navigator.pushNamed(context, '/events')),
              _NavIcon(icon: Icons.photo_library_outlined, label: 'Galeri', onTap: () => Navigator.pushNamed(context, '/gallery')),
            ],
          ),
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
 
