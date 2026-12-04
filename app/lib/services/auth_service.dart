import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/pengguna.dart';
import 'galat_api.dart';
import 'sesi_lokal.dart';

/// Layanan pendaftaran, login, dan pemulihan sesi.
class AuthService {
  final http.Client client;
  final String baseUrl;
  final SesiLokal sesi;

  AuthService({
    required this.client,
    required this.baseUrl,
    required this.sesi,
  });

  Future<Pengguna> masuk(String nim, String sandi) =>
      _kirim('/auth/masuk', {'nim': nim, 'sandi': sandi});

  Future<Pengguna> daftar(String nim, String nama, String sandi) =>
      _kirim('/auth/daftar', {'nim': nim, 'nama': nama, 'sandi': sandi});

  Future<Pengguna> _kirim(String jalur, Map<String, String> body) async {
    final http.Response res;
    try {
      res = await client
          .post(
            Uri.parse('$baseUrl$jalur'),
            headers: {'content-type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      throw const GalatApi('Server tidak terjangkau. Cek alamat API.');
    }

    final isi = _baca(res.body);
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw GalatApi(
        isi['pesan'] as String? ?? 'Gagal (kode ${res.statusCode})',
        kode: res.statusCode,
      );
    }

    final pengguna =
        Pengguna.fromJson(isi['pengguna'] as Map<String, dynamic>);
    await sesi.simpan(isi['token'] as String, pengguna);
    return pengguna;
  }

  Map<String, dynamic> _baca(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  /// Dipanggil saat aplikasi dinyalakan.
  Future<Pengguna?> pulihkanSesi() => sesi.pulihkan();

  Future<void> keluar() async {
    final token = sesi.token;
    if (token != null) {
      try {
        await client.post(
          Uri.parse('$baseUrl/auth/keluar'),
          headers: {'authorization': 'Bearer $token'},
        );
      } catch (_) {
        // Keluar tetap dilanjutkan walaupun server tidak terjangkau.
      }
    }
    await sesi.hapus();
  }
}
