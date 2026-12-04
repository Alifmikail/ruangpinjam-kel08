import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'models/pengguna.dart';
import 'pages/halaman_masuk.dart';
import 'pages/halaman_utama.dart';
import 'services/auth_service.dart';
import 'services/ruang_service.dart';
import 'services/sesi_lokal.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final client = http.Client();
  final sesi = SesiLokal();

  final auth = AuthService(client: client, baseUrl: apiUrl, sesi: sesi);
  final service = RuangService(client: client, baseUrl: apiUrl, sesi: sesi);

  // Kalau pernah login, langsung masuk tanpa mengetik ulang.
  final penggunaTersimpan = await auth.pulihkanSesi();

  runApp(RuangPinjamApp(
    service: service,
    auth: auth,
    penggunaAwal: penggunaTersimpan,
  ));
}

/// Akar aplikasi.
///
/// Kalau [auth] null, aplikasi langsung membuka halaman utama tanpa login.
/// Mode itu dipakai pada pengujian widget supaya tidak perlu server.
class RuangPinjamApp extends StatefulWidget {
  final RuangService service;
  final AuthService? auth;
  final Pengguna? penggunaAwal;

  const RuangPinjamApp({
    super.key,
    required this.service,
    this.auth,
    this.penggunaAwal,
  });

  @override
  State<RuangPinjamApp> createState() => _RuangPinjamAppState();
}

class _RuangPinjamAppState extends State<RuangPinjamApp> {
  Pengguna? _pengguna;

  @override
  void initState() {
    super.initState();
    _pengguna = widget.penggunaAwal;
  }

  bool get _perluMasuk => widget.auth != null && _pengguna == null;

  Future<void> _keluar() async {
    await widget.auth?.keluar();
    if (!mounted) return;
    setState(() => _pengguna = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RuangPinjam',
      debugShowCheckedModeBanner: false,
      theme: temaTerang,
      darkTheme: temaGelap,
      themeMode: ThemeMode.system,
      home: _perluMasuk
          ? HalamanMasuk(
              auth: widget.auth!,
              onBerhasil: (pengguna) => setState(() => _pengguna = pengguna),
            )
          : HalamanUtama(
              // Kunci ini memaksa halaman dibangun ulang saat pengguna berganti,
              // supaya daftar pengajuan tidak tercampur antar akun.
              key: ValueKey(_pengguna?.id ?? 'tamu'),
              service: widget.service,
              pengguna: _pengguna ?? const Pengguna.tamu(),
              onKeluar: widget.auth == null ? null : _keluar,
            ),
    );
  }
}
