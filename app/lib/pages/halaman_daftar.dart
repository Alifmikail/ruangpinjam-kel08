import 'package:flutter/material.dart';

import '../models/pengguna.dart';
import '../services/auth_service.dart';
import '../services/galat_api.dart';

/// Pendaftaran akun mahasiswa baru.
class HalamanDaftar extends StatefulWidget {
  final AuthService auth;
  final ValueChanged<Pengguna> onBerhasil;

  const HalamanDaftar({
    super.key,
    required this.auth,
    required this.onBerhasil,
  });

  @override
  State<HalamanDaftar> createState() => _HalamanDaftarState();
}

class _HalamanDaftarState extends State<HalamanDaftar> {
  final _nim = TextEditingController();
  final _nama = TextEditingController();
  final _sandi = TextEditingController();
  final _ulangSandi = TextEditingController();

  bool _memuat = false;
  String? _galat;

  @override
  void dispose() {
    _nim.dispose();
    _nama.dispose();
    _sandi.dispose();
    _ulangSandi.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    final nim = _nim.text.trim();
    final nama = _nama.text.trim();
    final sandi = _sandi.text;

    String? galat;
    if (nim.isEmpty) {
      galat = 'NIM wajib diisi';
    } else if (nama.isEmpty) {
      galat = 'Nama wajib diisi';
    } else if (sandi.length < 6) {
      galat = 'Sandi minimal 6 karakter';
    } else if (sandi != _ulangSandi.text) {
      galat = 'Ulangi sandi belum sama';
    }

    if (galat != null) {
      setState(() => _galat = galat);
      return;
    }

    setState(() {
      _memuat = true;
      _galat = null;
    });

    try {
      final pengguna = await widget.auth.daftar(nim, nama, sandi);
      if (!mounted) return;
      Navigator.pop(context);
      widget.onBerhasil(pengguna);
    } on GalatApi catch (e) {
      if (!mounted) return;
      setState(() => _galat = e.pesan);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            key: const Key('daftar-nim'),
            controller: _nim,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'NIM',
              prefixIcon: Icon(Icons.badge_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('daftar-nama'),
            controller: _nama,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nama lengkap',
              prefixIcon: Icon(Icons.person_outline_rounded),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('daftar-sandi'),
            controller: _sandi,
            obscureText: true,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Sandi',
              helperText: 'Minimal 6 karakter',
              prefixIcon: Icon(Icons.lock_outline_rounded),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('daftar-ulang-sandi'),
            controller: _ulangSandi,
            obscureText: true,
            onSubmitted: (_) => _daftar(),
            decoration: const InputDecoration(
              labelText: 'Ulangi sandi',
              prefixIcon: Icon(Icons.lock_reset_rounded),
              border: OutlineInputBorder(),
            ),
          ),
          if (_galat != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _galat!,
                style: TextStyle(color: cs.onErrorContainer),
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _memuat ? null : _daftar,
            icon: _memuat
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.person_add_alt_rounded),
            label: Text(_memuat ? 'Mendaftar...' : 'Buat Akun'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ],
      ),
    );
  }
}
