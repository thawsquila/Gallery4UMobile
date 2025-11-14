import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/stable_network_image.dart';
import '../config/api_config.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _auth = AuthService();
  Map<String, dynamic>? _user;
  bool _loading = false;
  bool _navigating = false;

  Future<void> _navTo(String route) async {
    if (_navigating) return;
    setState(() => _navigating = true);
    try {
      await Navigator.pushNamed(context, route);
    } finally {
      if (mounted) setState(() => _navigating = false);
    }
  }

  String _normalizeAvatar(String raw) {
    final v = (raw).trim();
    if (v.isEmpty) return '';
    final base = ApiConfig.baseUrl;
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
    return '$base/$p';
  }

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    setState(() => _loading = true);
    try {
      final res = await _auth.currentUser();
      setState(() => _user = res.$2);
    } catch (_) {
      // ignore
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    setState(() => _loading = true);
    try {
      await _auth.logoutRemote();
    } catch (_) {
      // ignore
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        Navigator.of(context).pushNamedAndRemoveUntil('/welcome', (route) => false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = (_user != null ? (_user!['name'] ?? _user!['nama'] ?? 'Guest') : 'Guest').toString();
    final email = (_user != null ? (_user!['email'] ?? '') : '').toString();
    final avatarRaw = (_user != null ? (_user!['avatar_url'] ?? _user!['photo_url'] ?? _user!['gambar_url'] ?? _user!['avatar'] ?? '') : '').toString();
    final avatar = _normalizeAvatar(avatarRaw);

    Widget settingsItem(IconData icon, String title, VoidCallback onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            margin: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F5FA),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: const TextStyle(color: AppColors.primary))),
                const Icon(Icons.chevron_right, color: AppColors.primary),
              ],
            ),
          ),
        );

    return Scaffold(
      body: Stack(
        children: [
          Container(
            height: 260,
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
          // Main scroll content below floating controls so buttons are on top
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
                    children: [
                      // Avatar + name + email
                      ClipRRect(
                        borderRadius: BorderRadius.circular(44),
                        child: avatar.isNotEmpty
                            ? StableNetworkImage(imageUrl: avatar, width: 88, height: 88, fit: BoxFit.cover, cacheWidth: 220)
                            : const CircleAvatar(radius: 44, backgroundColor: Color(0xFFE5ECF6)),
                      ),
                      const SizedBox(height: 12),
                      Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary)),
                      const SizedBox(height: 4),
                      Text(email, style: const TextStyle(color: AppColors.primaryAccent)),
                      const SizedBox(height: 16),
                      if (_user == null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFFDE68A)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Icon(Icons.info_outline, color: Color(0xFFF59E0B)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Anda saat ini masuk sebagai tamu. Silakan masuk atau buat akun untuk mengakses pengaturan akun.',
                                  style: TextStyle(color: AppColors.primary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => Navigator.pushNamed(context, '/login'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF495866),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 2,
                                ),
                                child: const Text('Masuk', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pushNamed(context, '/register'),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Color(0xFF495866), width: 1.2),
                                  foregroundColor: const Color(0xFF495866),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: const Text('Buat Akun', style: TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        // Settings
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Pengaturan', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ),
                        const SizedBox(height: 8),
                        settingsItem(Icons.photo_camera_outlined, 'Ubah Foto Profil', () async {
                          if (_navigating) return;
                          setState(() => _navigating = true);
                          try {
                            final ok = await Navigator.pushNamed(context, '/account/change-avatar');
                            if (ok == true) {
                              _loadUser();
                            }
                          } finally {
                            if (mounted) setState(() => _navigating = false);
                          }
                        }),
                        settingsItem(Icons.lock_outline, 'Ubah Kata Sandi', () {
                          _navTo('/account/change-password');
                        }),
                        settingsItem(Icons.notifications_none, 'Notifikasi', () {
                          _navTo('/notifications');
                        }),
                        settingsItem(Icons.info_outline, 'Tentang Aplikasi', () {
                          _navTo('/about');
                        }),
                        const SizedBox(height: 8),
                        // Logout
                        InkWell(
                          onTap: _logout,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEEF0),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: const [
                                Icon(Icons.logout, color: Colors.redAccent),
                                SizedBox(width: 12),
                                Expanded(child: Text('Logout', style: TextStyle(color: Colors.redAccent))),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Floating back button and title
          Positioned(
            left: 16,
            top: 12,
            child: SafeArea(
              child: Material(
                color: Colors.white.withValues(alpha: 0.15),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false),
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(Icons.arrow_back, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 16,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Center(
                child: Text(
                  'Akun Saya',
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
          if (_loading)
            Container(
              color: Colors.black12,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
