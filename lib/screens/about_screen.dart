import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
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
                    Color.fromRGBO(45, 85, 135, 1.0),
                    Color.fromRGBO(35, 65, 115, 1.0),
                    Color.fromRGBO(25, 45, 95, 1.0),
                  ],
                  stops: [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ),

          ListView(
            padding: const EdgeInsets.fromLTRB(16, 160, 16, 16),
            children: [
              Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, 12)),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Logo
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF3FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Gallery4U',
                  style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                Text(
                  'Versi 1.0.0',
                  style: GoogleFonts.poppins(color: AppColors.primaryAccent),
                ),
                const SizedBox(height: 16),
                Divider(color: Colors.black.withValues(alpha: 0.06)),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Deskripsi', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: AppColors.primary)),
                ),
                const SizedBox(height: 8),
                Text(
                  'Gallery4U adalah platform galeri digital untuk mendokumentasikan kegiatan, prestasi, dan momen terbaik SMKN 4 Bogor. Aplikasi ini memudahkan pengguna untuk melihat, membagikan, dan berinteraksi dengan konten visual.',
                  style: GoogleFonts.poppins(height: 1.6, color: AppColors.primary),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Informasi', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: AppColors.primary)),
                ),
                const SizedBox(height: 8),
                _InfoRow(icon: Icons.calendar_today_outlined, label: 'Dibuat', value: '2025'),
                _InfoRow(icon: Icons.school_outlined, label: 'Instansi', value: 'SMKN 4 Bogor'),
                _InfoRow(icon: Icons.public_outlined, label: 'Website', value: 'gallery4u.up.railway.app'),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Lisensi', style: GoogleFonts.poppins(fontWeight: FontWeight.w800, color: AppColors.primary)),
                ),
                const SizedBox(height: 8),
                Text(
                  'Aplikasi ini menggunakan pustaka open-source. Hak cipta masing-masing pemilik.\n© 2025 Gallery4U.',
                  style: GoogleFonts.poppins(height: 1.6, color: AppColors.primaryAccent),
                ),
              ],
            ),
          ),
        ],
      ),
          // Top bar: back + centered title (kept on TOP)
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
                          onTap: () {
                            final navigator = Navigator.of(context);
                            navigator.maybePop().then((popped) {
                              if (!popped) {
                                navigator.pushReplacementNamed('/account');
                              }
                            });
                          },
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
                            'Tentang Aplikasi',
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
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primaryAccent),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: GoogleFonts.poppins(color: AppColors.primary))),
          Text(value, style: GoogleFonts.poppins(color: AppColors.primaryAccent)),
        ],
      ),
    );
  }
}
