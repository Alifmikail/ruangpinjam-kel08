import 'package:flutter/material.dart';

import '../models/pengguna.dart';
import '../services/auth_service.dart';
import '../services/galat_api.dart';
import 'halaman_daftar.dart';

/// Halaman login. Mengembalikan [Pengguna] lewat callback [onBerhasil].
class HalamanMasuk extends StatefulWidget {
  final AuthService auth;
  final ValueChanged<Pengguna> onBerhasil;

  const HalamanMasuk({
    super.key,
    required this.auth,
    required this.onBerhasil,
  });

  @override
  State<HalamanMasuk> createState() => _HalamanMasukState();
}

class _HalamanMasukState extends State<HalamanMasuk> {
  final _nim = TextEditingController();
  final _sandi = TextEditingController();

  bool _memuat = false;
  bool _sandiTersembunyi = true;
  String? _galat;

  @override
  void dispose() {
    _nim.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    final nim = _nim.text.trim();
    final sandi = _sandi.text;

    if (nim.isEmpty || sandi.isEmpty) {
      setState(() => _galat = 'NIM dan sandi wajib diisi');
      return;
    }

    setState(() {
      _memuat = true;
      _galat = null;
    });

    try {
      final pengguna = await widget.auth.masuk(nim, sandi);
      if (!mounted) return;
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
    final teks = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 88,
                      height: 88,
                      errorBuilder: (_, __, ___) => Icon(
                        Icons.meeting_room_rounded,
                        size: 88,
                        color: cs.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'RuangPinjam',
                    textAlign: TextAlign.center,
                    style: teks.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Masuk untuk meminjam ruang dan lab',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    key: const Key('input-nim'),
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
                    key: const Key('input-sandi'),
                    controller: _sandi,
                    obscureText: _sandiTersembunyi,
                    onSubmitted: (_) => _masuk(),
                    decoration: InputDecoration(
                      labelText: 'Sandi',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _sandiTersembunyi
                            ? 'Tampilkan sandi'
                            : 'Sembunyikan sandi',
                        icon: Icon(
                          _sandiTersembunyi
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(
                          () => _sandiTersembunyi = !_sandiTersembunyi,
                        ),
                      ),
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
                      child: Row(
                        children: [
                          Icon(Icons.error_outline_rounded,
                              size: 18, color: cs.onErrorContainer),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _galat!,
                              style: TextStyle(color: cs.onErrorContainer),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: _memuat ? null : _masuk,
                    icon: _memuat
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child:
                                CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login_rounded),
                    label: Text(_memuat ? 'Memeriksa...' : 'Masuk'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _memuat
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => HalamanDaftar(
                                  auth: widget.auth,
                                  onBerhasil: widget.onBerhasil,
                                ),
                              ),
                            ),
                    child: const Text('Belum punya akun? Daftar di sini'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
