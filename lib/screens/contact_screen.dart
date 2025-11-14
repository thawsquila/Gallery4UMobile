import 'package:flutter/material.dart';

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kontak & Lokasi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Alamat Sekolah', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Jl. Contoh Alamat No. 123, Kota, Provinsi'),
          const SizedBox(height: 16),
          const Text('Lokasi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: const Color(0xFFE5ECF6),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: const Text('Google Maps akan ditampilkan di sini'),
          ),
        ],
      ),
    );
  }
}
