import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruang_pinjam/models/pengguna.dart';
import 'package:ruang_pinjam/models/ruang.dart';
import 'package:ruang_pinjam/services/auth_service.dart';
import 'package:ruang_pinjam/services/ruang_service.dart';
import 'package:ruang_pinjam/services/sesi_lokal.dart';

/// Data JSON tiruan, bentuknya sama dengan server/data/ruang.json.
final contohJsonRuang = [
  {
    'id': 1,
    'kode': 'TULT-0604',
    'gedung': 'TULT',
    'jenis': 'Kelas',
    'kapasitas': 40,
    'adaProyektor': true,
    'tersediaMulai': '2026-11-12T07:00:00.000',
  },
  {
    'id': 3,
    'kode': 'TULT-1401',
    'gedung': 'TULT',
    'jenis': 'Lab',
    'kapasitas': 30,
    'adaProyektor': false,
    'tersediaMulai': '2026-11-13T08:00:00.000',
  },
  {
    'id': 4,
    'kode': 'TULT-1601',
    'gedung': 'TULT',
    'jenis': 'Aula',
    'kapasitas': 200,
    'adaProyektor': true,
    'tersediaMulai': '2026-11-15T13:00:00.000',
  },
];

final contohRuang = Ruang.fromJson(contohJsonRuang.first);

/// Satu pengajuan berstatus Menunggu, bentuknya sama dengan balasan server.
Map<String, dynamic> contohJsonPengajuan({
  int id = 1,
  String kodeRuang = 'TULT-0604',
  String status = 'Menunggu',
  String catatan = '',
}) =>
    {
      'id': id,
      'idPemohon': 2,
      'namaPemohon': 'Muhammad Alif Mikail Widayaka',
      'kodeRuang': kodeRuang,
      'tanggal': '2026-11-20T00:00:00.000',
      'jamMulai': '08:00',
      'jamSelesai': '10:00',
      'keperluan': 'Rapat himpunan',
      'status': status,
      'catatan': catatan,
    };

const contohMahasiswa = Pengguna(
  id: 2,
  nim: '102022300094',
  nama: 'Muhammad Alif Mikail Widayaka',
  peran: Peran.mahasiswa,
);

const contohPengelola = Pengguna(
  id: 1,
  nim: 'admin',
  nama: 'Pengelola Sarana',
  peran: Peran.pengelola,
);

/// Service dengan MockClient yang selalu berhasil.
RuangService serviceBerhasil({List<Map<String, dynamic>>? pengajuan}) =>
    RuangService(
      baseUrl: 'http://tes',
      client: MockClient((req) async {
        if (req.url.path == '/ruang') {
          return http.Response(jsonEncode(contohJsonRuang), 200);
        }
        if (req.url.path == '/pengajuan') {
          return http.Response(jsonEncode(pengajuan ?? []), 200);
        }
        return http.Response('[]', 200);
      }),
    );

/// Service dengan MockClient yang selalu gagal (server mati).
RuangService serviceGagal() => RuangService(
      baseUrl: 'http://tes',
      client: MockClient((req) async => http.Response('error', 500)),
    );

/// AuthService tiruan yang menerima satu pasang NIM dan sandi saja.
AuthService authTiruan({
  String nimBenar = '102022300094',
  String sandiBenar = 'mahasiswa123',
  Pengguna pengguna = contohMahasiswa,
}) {
  return AuthService(
    baseUrl: 'http://tes',
    sesi: SesiLokal(),
    client: MockClient((req) async {
      final body = req.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(req.body) as Map<String, dynamic>;

      if (req.url.path == '/auth/masuk') {
        if (body['nim'] == nimBenar && body['sandi'] == sandiBenar) {
          return http.Response(
            jsonEncode({'token': 'token-tes', 'pengguna': pengguna.toJson()}),
            200,
          );
        }
        return http.Response(
          jsonEncode({'pesan': 'NIM atau sandi salah'}),
          401,
        );
      }

      if (req.url.path == '/auth/daftar') {
        if (body['nim'] == nimBenar) {
          return http.Response(
            jsonEncode({'pesan': 'NIM sudah terdaftar'}),
            409,
          );
        }
        return http.Response(
          jsonEncode({
            'token': 'token-baru',
            'pengguna': {
              'id': 9,
              'nim': body['nim'],
              'nama': body['nama'],
              'peran': 'mahasiswa',
            },
          }),
          201,
        );
      }

      return http.Response('{}', 200);
    }),
  );
}
