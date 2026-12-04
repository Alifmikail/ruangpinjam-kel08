import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruang_pinjam/models/pengajuan.dart';
import 'package:ruang_pinjam/models/ruang.dart';
import 'package:ruang_pinjam/services/galat_api.dart';
import 'package:ruang_pinjam/services/ruang_service.dart';
import 'package:ruang_pinjam/services/sesi_lokal.dart';

import 'data_contoh.dart';

Pengajuan contohKiriman() => Pengajuan(
      kodeRuang: 'TULT-0604',
      tanggal: DateTime(2026, 11, 20),
      jamMulai: '08:00',
      jamSelesai: '10:00',
      keperluan: 'Rapat',
    );

void main() {
  group('RuangService dengan MockClient', () {
    test('ambilDaftarRuang mengubah JSON menjadi List<Ruang>', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async {
          expect(req.url.toString(), 'http://tes/ruang');
          return http.Response(jsonEncode(contohJsonRuang), 200);
        }),
      );

      final hasil = await service.ambilDaftarRuang();

      expect(hasil.length, 3);
      expect(hasil.first.kode, 'TULT-0604');
      expect(hasil.first.adaProyektor, isTrue);
      expect(hasil.first.tersediaMulai, DateTime(2026, 11, 12, 7));
    });

    test('penyaringan dikirim sebagai query parameter', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async {
          expect(req.url.queryParameters['jenis'], 'Lab');
          expect(req.url.queryParameters['minKapasitas'], '30');
          return http.Response('[]', 200);
        }),
      );

      await service.ambilDaftarRuang(jenis: 'Lab', minKapasitas: 30);
    });

    test('ambilRuang mengambil satu ruang berdasarkan id', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async {
          expect(req.url.path, '/ruang/3');
          return http.Response(jsonEncode(contohJsonRuang[1]), 200);
        }),
      );

      final ruang = await service.ambilRuang(3);
      expect(ruang.kode, 'TULT-1401');
      expect(ruang.jenis, 'Lab');
    });

    test('ambilGedung membaca endpoint khas /gedung', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async => http.Response(
              jsonEncode([
                {'gedung': 'TULT', 'jumlahRuang': 4},
                {'gedung': 'Gedung FIT', 'jumlahRuang': 2},
              ]),
              200,
            )),
      );

      final daftar = await service.ambilGedung();
      expect(daftar.length, 2);
      expect(daftar.first.nama, 'TULT');
      expect(daftar.first.jumlahRuang, 4);
    });

    test('status selain 200 melempar Exception', () async {
      expect(serviceGagal().ambilDaftarRuang(), throwsException);
    });
  });

  group('Token sesi', () {
    test('token disisipkan ke header Authorization', () async {
      final sesi = SesiLokal()..token = 'token-tes';
      final service = RuangService(
        baseUrl: 'http://tes',
        sesi: sesi,
        client: MockClient((req) async {
          expect(req.headers['authorization'], 'Bearer token-tes');
          return http.Response('[]', 200);
        }),
      );

      await service.ambilPengajuan();
    });

    test('tanpa token, header Authorization tidak dikirim', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async {
          expect(req.headers.containsKey('authorization'), isFalse);
          return http.Response('[]', 200);
        }),
      );

      await service.ambilPengajuan();
    });
  });

  group('Pengajuan', () {
    test('kirimPengajuan mengirim JSON dengan POST', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async {
          expect(req.method, 'POST');
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['kodeRuang'], 'TULT-0604');
          return http.Response(jsonEncode(contohJsonPengajuan()), 201);
        }),
      );

      final hasil = await service.kirimPengajuan(contohKiriman());
      expect(hasil.id, 1);
      expect(hasil.status, StatusPengajuan.menunggu);
    });

    test('jadwal bentrok melempar GalatApi dengan kode 409', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async => http.Response(
              jsonEncode({
                'pesan': 'Ruang TULT-0604 sudah dipakai 08:00-10:00',
                'bentrokDengan': contohJsonPengajuan(),
              }),
              409,
            )),
      );

      try {
        await service.kirimPengajuan(contohKiriman());
        fail('Seharusnya melempar GalatApi');
      } on GalatApi catch (e) {
        expect(e.bentrok, isTrue);
        expect(e.pesan, contains('sudah dipakai'));
        expect(e.bentrokDengan, isNotNull);
      }
    });

    test('ubahStatus mengirim PATCH berisi status dan catatan', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async {
          expect(req.method, 'PATCH');
          expect(req.url.path, '/pengajuan/1/status');
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['status'], 'Ditolak');
          expect(body['catatan'], 'Ruang dipakai fakultas');
          return http.Response(
            jsonEncode(contohJsonPengajuan(
              status: 'Ditolak',
              catatan: 'Ruang dipakai fakultas',
            )),
            200,
          );
        }),
      );

      final hasil = await service.ubahStatus(
        1,
        StatusPengajuan.ditolak,
        catatan: 'Ruang dipakai fakultas',
      );
      expect(hasil.status, StatusPengajuan.ditolak);
      expect(hasil.catatan, 'Ruang dipakai fakultas');
    });

    test('batalkan mengubah status menjadi Dibatalkan', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async {
          expect(req.url.path, '/pengajuan/1/batal');
          return http.Response(
            jsonEncode(contohJsonPengajuan(status: 'Dibatalkan')),
            200,
          );
        }),
      );

      final hasil = await service.batalkan(1);
      expect(hasil.status, StatusPengajuan.dibatalkan);
    });

    test('ambilJadwal membaca jam yang sudah terpakai', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async {
          expect(req.url.queryParameters['tanggal'], '2026-11-20');
          return http.Response(
            jsonEncode({
              'kodeRuang': 'TULT-0604',
              'terpakai': [
                {
                  'jamMulai': '08:00',
                  'jamSelesai': '10:00',
                  'status': 'Disetujui',
                },
              ],
            }),
            200,
          );
        }),
      );

      final hasil = await service.ambilJadwal(1, DateTime(2026, 11, 20));
      expect(hasil, hasLength(1));
      expect(hasil.first.jamMulai, '08:00');
    });

    test('tanpa login server membalas 401 dan menjadi GalatApi', () async {
      final service = RuangService(
        baseUrl: 'http://tes',
        client: MockClient((req) async => http.Response(
              jsonEncode({'pesan': 'Perlu login'}),
              401,
            )),
      );

      expect(
        service.ambilPengajuan(),
        throwsA(isA<GalatApi>().having((e) => e.kode, 'kode', 401)),
      );
    });
  });

  group('Model', () {
    test('Ruang toJson lalu fromJson menghasilkan data yang sama', () {
      final json = contohRuang.toJson();
      final balik = Ruang.fromJson(json);
      expect(balik.kode, contohRuang.kode);
      expect(balik.tersediaMulai, contohRuang.tersediaMulai);
      expect(json['tersediaMulai'], '2026-11-12T07:00:00.000');
    });

    test('Pengajuan membaca keempat status dari server', () {
      for (final teks in ['Menunggu', 'Disetujui', 'Ditolak', 'Dibatalkan']) {
        final p = Pengajuan.fromJson(contohJsonPengajuan(status: teks));
        expect(p.status.label, teks);
      }
    });

    test('status yang tidak dikenal dianggap Menunggu', () {
      final p = Pengajuan.fromJson(contohJsonPengajuan(status: 'Entah'));
      expect(p.status, StatusPengajuan.menunggu);
    });
  });
}
