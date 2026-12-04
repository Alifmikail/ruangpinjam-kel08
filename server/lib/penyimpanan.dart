/// Penyimpanan data server ke berkas JSON di folder data/.
///
/// Dipakai supaya data pengguna dan pengajuan tidak hilang setiap kali
/// server dimatikan, tanpa perlu memasang database terpisah.
library;

import 'dart:convert';
import 'dart:io';

import 'model.dart';
import 'sandi.dart';

class Penyimpanan {
  final Directory folderData;

  Penyimpanan(String jalurData) : folderData = Directory(jalurData);

  final List<Map<String, dynamic>> daftarRuang = [];
  final List<Pengguna> daftarPengguna = [];
  final List<Pengajuan> daftarPengajuan = [];

  File get _berkasRuang => File('${folderData.path}/ruang.json');
  File get _berkasPengguna => File('${folderData.path}/pengguna.json');
  File get _berkasPengajuan => File('${folderData.path}/pengajuan.json');

  /// Membaca ketiga berkas. Berkas yang belum ada akan dibuat.
  Future<void> muat() async {
    if (!await folderData.exists()) {
      await folderData.create(recursive: true);
    }

    daftarRuang
      ..clear()
      ..addAll((await _bacaList(_berkasRuang)).cast<Map<String, dynamic>>());

    daftarPengguna
      ..clear()
      ..addAll((await _bacaList(_berkasPengguna))
          .map((e) => Pengguna.fromJson(e as Map<String, dynamic>)));

    daftarPengajuan
      ..clear()
      ..addAll((await _bacaList(_berkasPengajuan))
          .map((e) => Pengajuan.fromJson(e as Map<String, dynamic>)));

    if (daftarPengguna.isEmpty) {
      await _buatAkunAwal();
    }
  }

  Future<List<dynamic>> _bacaList(File berkas) async {
    if (!await berkas.exists()) return [];
    final isi = (await berkas.readAsString()).trim();
    if (isi.isEmpty) return [];
    return jsonDecode(isi) as List;
  }

  /// Akun bawaan agar aplikasi bisa langsung dicoba tanpa daftar manual.
  Future<void> _buatAkunAwal() async {
    daftarPengguna.addAll([
      Pengguna(
        id: 1,
        nim: 'admin',
        nama: 'Pengelola Sarana',
        sandiHash: hashSandi('admin123'),
        peran: Peran.pengelola,
      ),
      Pengguna(
        id: 2,
        nim: '102022300094',
        nama: 'Muhammad Alif Mikail Widayaka',
        sandiHash: hashSandi('mahasiswa123'),
        peran: Peran.mahasiswa,
      ),
    ]);
    await simpanPengguna();
  }

  Future<void> simpanPengguna() => _tulis(
        _berkasPengguna,
        daftarPengguna.map((p) => p.toJson()).toList(),
      );

  Future<void> simpanPengajuan() => _tulis(
        _berkasPengajuan,
        daftarPengajuan.map((p) => p.toJson()).toList(),
      );

  Future<void> _tulis(File berkas, Object data) async {
    const penulis = JsonEncoder.withIndent('  ');
    await berkas.writeAsString(penulis.convert(data));
  }

  int get idPenggunaBerikutnya => daftarPengguna.isEmpty
      ? 1
      : daftarPengguna.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1;

  int get idPengajuanBerikutnya => daftarPengajuan.isEmpty
      ? 1
      : daftarPengajuan.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1;

  Pengguna? cariPenggunaNim(String nim) {
    for (final p in daftarPengguna) {
      if (p.nim == nim) return p;
    }
    return null;
  }

  Pengguna? cariPenggunaId(int id) {
    for (final p in daftarPengguna) {
      if (p.id == id) return p;
    }
    return null;
  }

  Pengajuan? cariPengajuan(int id) {
    for (final p in daftarPengajuan) {
      if (p.id == id) return p;
    }
    return null;
  }

  void gantiPengajuan(Pengajuan baru) {
    final i = daftarPengajuan.indexWhere((p) => p.id == baru.id);
    if (i != -1) daftarPengajuan[i] = baru;
  }
}
