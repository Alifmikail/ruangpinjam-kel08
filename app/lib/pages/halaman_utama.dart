import 'package:flutter/material.dart';

import '../models/pengajuan.dart';
import '../models/pengguna.dart';
import '../models/ruang.dart';
import '../services/galat_api.dart';
import '../services/ruang_service.dart';
import 'halaman_form_pengajuan.dart';
import 'halaman_kelola.dart';
import 'halaman_pengajuan.dart';
import 'halaman_profil.dart';
import 'halaman_ruang.dart';

/// Kerangka utama: NavigationBar 3 tab + IndexedStack.
/// Isi tab kedua berbeda tergantung peran pengguna.
class HalamanUtama extends StatefulWidget {
  final RuangService service;
  final Pengguna pengguna;
  final VoidCallback? onKeluar;

  const HalamanUtama({
    super.key,
    required this.service,
    this.pengguna = const Pengguna.tamu(),
    this.onKeluar,
  });

  @override
  State<HalamanUtama> createState() => _HalamanUtamaState();
}

class _HalamanUtamaState extends State<HalamanUtama> {
  int _indexTab = 0;

  List<Pengajuan> _daftarPengajuan = [];
  bool _memuat = false;

  bool get _pengelola => widget.pengguna.pengelola;

  @override
  void initState() {
    super.initState();
    _muatPengajuan();
  }

  /// Mengambil pengajuan dari server. Kegagalan tidak dianggap fatal:
  /// aplikasi tetap bisa dipakai untuk melihat daftar ruang.
  Future<void> _muatPengajuan() async {
    setState(() => _memuat = true);
    try {
      final hasil = await widget.service.ambilPengajuan();
      if (!mounted) return;
      setState(() => _daftarPengajuan = hasil);
    } catch (_) {
      if (!mounted) return;
      setState(() => _daftarPengajuan = []);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  void _pesan(String teks) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _bukaForm({Ruang? ruang}) async {
    final hasil = await Navigator.push<Pengajuan>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanFormPengajuan(ruangAwal: ruang),
      ),
    );
    if (!mounted || hasil == null) return;

    try {
      final tersimpan = await widget.service.kirimPengajuan(hasil);
      if (!mounted) return;
      setState(() {
        _daftarPengajuan = [tersimpan, ..._daftarPengajuan];
        _indexTab = 1;
      });
      _pesan('Pengajuan ${tersimpan.kodeRuang} terkirim, menunggu persetujuan');
    } on GalatApi catch (e) {
      _pesan(e.bentrok ? 'Jadwal bentrok. ${e.pesan}' : e.pesan);
    } catch (_) {
      _pesan('Server tidak terjangkau. Pengajuan belum tersimpan.');
    }
  }

  Future<void> _batalkan(Pengajuan p) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan pengajuan?'),
        content: Text(
          'Pengajuan ${p.kodeRuang} pada ${p.jamMulai}-${p.jamSelesai} '
          'akan dibatalkan dan ruangnya kembali bisa dipinjam orang lain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, batalkan'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    await _jalankan(
      () => widget.service.batalkan(p.id),
      sukses: 'Pengajuan ${p.kodeRuang} dibatalkan',
    );
  }

  Future<void> _setujui(Pengajuan p) => _jalankan(
        () => widget.service.ubahStatus(p.id, StatusPengajuan.disetujui),
        sukses: 'Pengajuan ${p.kodeRuang} disetujui',
      );

  Future<void> _tolak(Pengajuan p, String catatan) => _jalankan(
        () => widget.service
            .ubahStatus(p.id, StatusPengajuan.ditolak, catatan: catatan),
        sukses: 'Pengajuan ${p.kodeRuang} ditolak',
      );

  /// Menjalankan aksi ke server lalu memperbarui daftar di layar.
  Future<void> _jalankan(
    Future<Pengajuan> Function() aksi, {
    required String sukses,
  }) async {
    try {
      final hasil = await aksi();
      if (!mounted) return;
      setState(() {
        _daftarPengajuan = [
          for (final p in _daftarPengajuan) p.id == hasil.id ? hasil : p,
        ];
      });
      _pesan(sukses);
    } on GalatApi catch (e) {
      _pesan(e.pesan);
    } catch (_) {
      _pesan('Server tidak terjangkau.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final judul = [
      'Ruang',
      _pengelola ? 'Kelola Pengajuan' : 'Pengajuan Saya',
      'Profil',
    ];

    final jumlahBadge = _pengelola
        ? _daftarPengajuan.where((p) => p.status.menunggu).length
        : _daftarPengajuan.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(judul[_indexTab]),
        actions: [
          if (_indexTab == 1)
            IconButton(
              tooltip: 'Muat ulang',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _muatPengajuan,
            ),
        ],
      ),
      body: IndexedStack(
        index: _indexTab,
        children: [
          HalamanRuang(
            service: widget.service,
            onAjukan: _pengelola ? null : (ruang) => _bukaForm(ruang: ruang),
          ),
          if (_pengelola)
            HalamanKelola(
              daftar: _daftarPengajuan,
              memuat: _memuat,
              onMuatUlang: _muatPengajuan,
              onSetujui: _setujui,
              onTolak: _tolak,
            )
          else
            HalamanPengajuan(
              daftar: _daftarPengajuan,
              memuat: _memuat,
              onMuatUlang: _muatPengajuan,
              onBatal: _batalkan,
            ),
          HalamanProfil(
            service: widget.service,
            pengguna: widget.pengguna,
            onKeluar: widget.onKeluar,
          ),
        ],
      ),
      floatingActionButton: (_pengelola || _indexTab == 2)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _bukaForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Ajukan'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indexTab,
        onDestinationSelected: (i) => setState(() => _indexTab = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room_rounded),
            label: 'Ruang',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: jumlahBadge > 0,
              label: Text('$jumlahBadge'),
              child: Icon(
                _pengelola
                    ? Icons.fact_check_outlined
                    : Icons.assignment_outlined,
              ),
            ),
            selectedIcon: Icon(
              _pengelola
                  ? Icons.fact_check_rounded
                  : Icons.assignment_rounded,
            ),
            label: _pengelola ? 'Kelola' : 'Pengajuan Saya',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
