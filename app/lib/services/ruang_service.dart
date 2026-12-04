import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/pengajuan.dart';
import '../models/ruang.dart';
import 'galat_api.dart';
import 'sesi_lokal.dart';

/// Layanan pemanggil REST API RuangPinjam.
/// Client disuntikkan lewat konstruktor agar bisa diganti MockClient saat test.
/// [sesi] boleh null kalau endpoint yang dipakai tidak butuh login.
class RuangService {
  final http.Client client;
  final String baseUrl;
  final SesiLokal? sesi;

  RuangService({required this.client, required this.baseUrl, this.sesi});

  Map<String, String> get _header {
    final token = sesi?.token;
    return {
      'content-type': 'application/json',
      if (token != null) 'authorization': 'Bearer $token',
    };
  }

  // ------------------------------------------------------------- ruang

  Future<List<Ruang>> ambilDaftarRuang({
    String? jenis,
    String? cari,
    int? minKapasitas,
  }) async {
    final query = <String, String>{
      if (jenis != null) 'jenis': jenis,
      if (cari != null && cari.isNotEmpty) 'cari': cari,
      if (minKapasitas != null) 'minKapasitas': '$minKapasitas',
    };
    final uri = Uri.parse('$baseUrl/ruang')
        .replace(queryParameters: query.isEmpty ? null : query);

    final res = await client.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat ruang (kode ${res.statusCode})');
    }
    final data = jsonDecode(res.body) as List;
    return data.map((e) => Ruang.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Ruang> ambilRuang(int id) async {
    final res = await client.get(Uri.parse('$baseUrl/ruang/$id'));
    if (res.statusCode != 200) {
      throw Exception('Ruang $id tidak ditemukan');
    }
    return Ruang.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// Endpoint khas tema: GET /gedung
  Future<List<Gedung>> ambilGedung() async {
    final res = await client.get(Uri.parse('$baseUrl/gedung'));
    if (res.statusCode != 200) {
      throw Exception('Gagal memuat gedung (kode ${res.statusCode})');
    }
    final data = jsonDecode(res.body) as List;
    return data.map((e) => Gedung.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Jam yang sudah terpakai di sebuah ruang pada tanggal tertentu.
  Future<List<JamTerpakai>> ambilJadwal(int idRuang, DateTime tanggal) async {
    final hari = tanggal.toIso8601String().split('T').first;
    final res = await client
        .get(Uri.parse('$baseUrl/ruang/$idRuang/jadwal?tanggal=$hari'));
    if (res.statusCode != 200) return const [];

    final isi = jsonDecode(res.body) as Map<String, dynamic>;
    return (isi['terpakai'] as List)
        .map((e) => JamTerpakai.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  // --------------------------------------------------------- pengajuan

  /// Mahasiswa menerima pengajuan miliknya, pengelola menerima semuanya.
  Future<List<Pengajuan>> ambilPengajuan() async {
    final res = await client.get(
      Uri.parse('$baseUrl/pengajuan'),
      headers: _header,
    );
    _periksa(res);
    final data = jsonDecode(res.body) as List;
    return data
        .map((e) => Pengajuan.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Mengirim pengajuan baru. Melempar [GalatApi] dengan kode 409
  /// kalau jadwalnya bentrok dengan peminjaman lain.
  Future<Pengajuan> kirimPengajuan(Pengajuan pengajuan) async {
    final res = await client.post(
      Uri.parse('$baseUrl/pengajuan'),
      headers: _header,
      body: jsonEncode(pengajuan.toJson()),
    );
    _periksa(res, terima: 201);
    return Pengajuan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// Pengelola menyetujui atau menolak sebuah pengajuan.
  Future<Pengajuan> ubahStatus(
    int id,
    StatusPengajuan status, {
    String catatan = '',
  }) async {
    final res = await client.patch(
      Uri.parse('$baseUrl/pengajuan/$id/status'),
      headers: _header,
      body: jsonEncode({'status': status.label, 'catatan': catatan}),
    );
    _periksa(res);
    return Pengajuan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// Mahasiswa membatalkan pengajuannya sendiri.
  Future<Pengajuan> batalkan(int id) async {
    final res = await client.post(
      Uri.parse('$baseUrl/pengajuan/$id/batal'),
      headers: _header,
    );
    _periksa(res);
    return Pengajuan.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// Ringkasan angka untuk pengelola.
  Future<Map<String, dynamic>> ambilStatistik() async {
    final res = await client.get(
      Uri.parse('$baseUrl/statistik'),
      headers: _header,
    );
    _periksa(res);
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  /// Mengubah respons gagal menjadi [GalatApi] berisi pesan dari server.
  void _periksa(http.Response res, {int terima = 200}) {
    if (res.statusCode == terima) return;

    Map<String, dynamic> isi;
    try {
      isi = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      isi = {};
    }

    throw GalatApi(
      isi['pesan'] as String? ?? 'Permintaan gagal (kode ${res.statusCode})',
      kode: res.statusCode,
      bentrokDengan: isi['bentrokDengan'] as Map<String, dynamic>?,
    );
  }
}
