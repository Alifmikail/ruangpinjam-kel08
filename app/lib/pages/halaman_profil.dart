import 'package:flutter/material.dart';

import '../config.dart';
import '../models/pengguna.dart';
import '../services/ruang_service.dart';
import 'halaman_gedung.dart';

/// Tab Profil: identitas pengguna yang sedang login dan akses ke daftar gedung.
class HalamanProfil extends StatelessWidget {
  final RuangService service;
  final Pengguna pengguna;
  final VoidCallback? onKeluar;

  const HalamanProfil({
    super.key,
    required this.service,
    this.pengguna = const Pengguna.tamu(),
    this.onKeluar,
  });

  Future<void> _konfirmasiKeluar(BuildContext context) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda perlu memasukkan NIM dan sandi lagi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yakin == true) onKeluar?.call();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset(
              'assets/images/logo.png',
              width: 96,
              height: 96,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.account_circle_rounded, size: 96, color: cs.primary),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            pengguna.nama,
            textAlign: TextAlign.center,
            style: teks.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Center(
          child: Text(
            'NIM ${pengguna.nim}',
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Chip(
            avatar: Icon(
              pengguna.pengelola
                  ? Icons.verified_user_rounded
                  : Icons.school_rounded,
              size: 16,
            ),
            label: Text(pengguna.pengelola ? 'Pengelola Sarana' : 'Mahasiswa'),
          ),
        ),
        const SizedBox(height: 24),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.apartment_rounded, color: cs.primary),
                title: const Text('Daftar Gedung'),
                subtitle: const Text('Gedung dan jumlah ruangnya'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HalamanGedung(service: service),
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.group_rounded, color: cs.primary),
                title: const Text('Kelompok'),
                subtitle: const Text('Kelompok 08 · RuangPinjam'),
              ),
              ListTile(
                leading: Icon(Icons.dns_rounded, color: cs.primary),
                title: const Text('Alamat API'),
                subtitle: const Text(apiUrl),
              ),
            ],
          ),
        ),
        if (onKeluar != null) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _konfirmasiKeluar(context),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar'),
            style: OutlinedButton.styleFrom(
              foregroundColor: cs.error,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ],
    );
  }
}
