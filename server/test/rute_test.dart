import 'dart:convert';
import 'dart:io';

import 'package:ruang_pinjam_server/penyimpanan.dart';
import 'package:ruang_pinjam_server/rute.dart';
import 'package:ruang_pinjam_server/sesi.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

late Directory folderSementara;
late Handler aplikasi;

/// Menyiapkan server dengan folder data baru agar test tidak saling menimpa.
Future<void> siapkan() async {
  folderSementara = await Directory.systemTemp.createTemp('ruangpinjam_test');
  await File('${folderSementara.path}/ruang.json').writeAsString(jsonEncode([
    {
      'id': 1,
      'kode': 'TULT-0604',
      'gedung': 'TULT',
      'jenis': 'Kelas',
      'kapasitas': 40,
      'adaProyektor': true,
      'tersediaMulai': '2026-12-10T07:00:00.000',
    },
    {
      'id': 2,
      'kode': 'TULT-1401',
      'gedung': 'TULT',
      'jenis': 'Lab',
      'kapasitas': 30,
      'adaProyektor': false,
      'tersediaMulai': '2026-12-10T08:00:00.000',
    },
  ]));

  final data = Penyimpanan(folderSementara.path);
  await data.muat();
  final sesi = Sesi();

  aplikasi = Pipeline()
      .addMiddleware(middlewarePengguna(sesi, data))
      .addHandler(buatRouter(data, sesi).call);
}

Future<Response> kirim(
  String metode,
  String jalur, {
  Object? body,
  String? token,
}) async {
  return await aplikasi(Request(
    metode,
    Uri.parse('http://tes$jalur'),
    headers: {
      'content-type': 'application/json',
      if (token != null) 'authorization': 'Bearer $token',
    },
    body: body == null ? null : jsonEncode(body),
  ));
}

Future<Map<String, dynamic>> isiObjek(Response res) async =>
    jsonDecode(await res.readAsString()) as Map<String, dynamic>;

Future<List<dynamic>> isiList(Response res) async =>
    jsonDecode(await res.readAsString()) as List;

Future<String> masukSebagai(String nim, String sandi) async {
  final res = await kirim('POST', '/auth/masuk',
      body: {'nim': nim, 'sandi': sandi});
  return (await isiObjek(res))['token'] as String;
}

Map<String, Object> contohPengajuan({
  String kodeRuang = 'TULT-0604',
  String tanggal = '2026-12-10',
  String jamMulai = '10:00',
  String jamSelesai = '12:00',
}) =>
    {
      'kodeRuang': kodeRuang,
      'tanggal': tanggal,
      'jamMulai': jamMulai,
      'jamSelesai': jamSelesai,
      'keperluan': 'Rapat kelompok',
    };

void main() {
  setUp(siapkan);
  tearDown(() async => folderSementara.delete(recursive: true));

  group('ruang', () {
    test('GET /ruang mengembalikan semua ruang', () async {
      final res = await kirim('GET', '/ruang');
      expect(res.statusCode, 200);
      expect(await isiList(res), hasLength(2));
    });

    test('GET /ruang?jenis=Lab menyaring berdasarkan jenis', () async {
      final res = await kirim('GET', '/ruang?jenis=Lab');
      final data = await isiList(res);
      expect(data, hasLength(1));
      expect((data.first as Map)['kode'], 'TULT-1401');
    });

    test('GET /ruang?minKapasitas=35 menyaring kapasitas', () async {
      final data = await isiList(await kirim('GET', '/ruang?minKapasitas=35'));
      expect(data, hasLength(1));
    });

    test('GET /ruang/99 mengembalikan 404', () async {
      expect((await kirim('GET', '/ruang/99')).statusCode, 404);
    });
  });

  group('autentikasi', () {
    test('akun bawaan pengelola bisa login', () async {
      final res = await kirim('POST', '/auth/masuk',
          body: {'nim': 'admin', 'sandi': 'admin123'});
      expect(res.statusCode, 200);
      final isi = await isiObjek(res);
      expect(isi['token'], isNotEmpty);
      expect((isi['pengguna'] as Map)['peran'], 'pengelola');
    });

    test('sandi salah ditolak dengan 401', () async {
      final res = await kirim('POST', '/auth/masuk',
          body: {'nim': 'admin', 'sandi': 'salah'});
      expect(res.statusCode, 401);
    });

    test('pendaftaran baru menghasilkan token', () async {
      final res = await kirim('POST', '/auth/daftar', body: {
        'nim': '102022300001',
        'nama': 'Mahasiswa Baru',
        'sandi': 'rahasia123',
      });
      expect(res.statusCode, 201);
      expect((await isiObjek(res))['token'], isNotEmpty);
    });

    test('NIM yang sudah dipakai ditolak dengan 409', () async {
      final res = await kirim('POST', '/auth/daftar', body: {
        'nim': 'admin',
        'nama': 'Tiruan',
        'sandi': 'rahasia123',
      });
      expect(res.statusCode, 409);
    });

    test('sandi kurang dari 6 karakter ditolak', () async {
      final res = await kirim('POST', '/auth/daftar', body: {
        'nim': '102022300002',
        'nama': 'Mahasiswa',
        'sandi': '123',
      });
      expect(res.statusCode, 400);
    });

    test('respons tidak pernah membocorkan hash sandi', () async {
      final res = await kirim('POST', '/auth/masuk',
          body: {'nim': 'admin', 'sandi': 'admin123'});
      final pengguna = (await isiObjek(res))['pengguna'] as Map;
      expect(pengguna.containsKey('sandiHash'), isFalse);
    });
  });

  group('pengajuan', () {
    test('tanpa token ditolak dengan 401', () async {
      expect((await kirim('GET', '/pengajuan')).statusCode, 401);
    });

    test('mahasiswa bisa mengajukan peminjaman', () async {
      final token = await masukSebagai('102022300094', 'mahasiswa123');
      final res = await kirim('POST', '/pengajuan',
          body: contohPengajuan(), token: token);
      expect(res.statusCode, 201);
      final isi = await isiObjek(res);
      expect(isi['status'], 'Menunggu');
      expect(isi['namaPemohon'], contains('Alif'));
    });

    test('jadwal yang bentrok ditolak dengan 409', () async {
      final token = await masukSebagai('102022300094', 'mahasiswa123');
      await kirim('POST', '/pengajuan',
          body: contohPengajuan(), token: token);

      final res = await kirim(
        'POST',
        '/pengajuan',
        body: contohPengajuan(jamMulai: '11:00', jamSelesai: '13:00'),
        token: token,
      );
      expect(res.statusCode, 409);
      expect((await isiObjek(res))['bentrokDengan'], isNotNull);
    });

    test('jam yang bersambung tanpa menimpa tetap diterima', () async {
      final token = await masukSebagai('102022300094', 'mahasiswa123');
      await kirim('POST', '/pengajuan',
          body: contohPengajuan(), token: token);

      final res = await kirim(
        'POST',
        '/pengajuan',
        body: contohPengajuan(jamMulai: '12:00', jamSelesai: '14:00'),
        token: token,
      );
      expect(res.statusCode, 201);
    });

    test('keperluan kosong ditolak', () async {
      final token = await masukSebagai('102022300094', 'mahasiswa123');
      final body = contohPengajuan()..['keperluan'] = '';
      final res = await kirim('POST', '/pengajuan', body: body, token: token);
      expect(res.statusCode, 400);
    });
  });

  group('persetujuan', () {
    Future<int> ajukan(String token) async {
      final res = await kirim('POST', '/pengajuan',
          body: contohPengajuan(), token: token);
      return (await isiObjek(res))['id'] as int;
    }

    test('pengelola bisa menyetujui pengajuan', () async {
      final mhs = await masukSebagai('102022300094', 'mahasiswa123');
      final id = await ajukan(mhs);
      final admin = await masukSebagai('admin', 'admin123');

      final res = await kirim('PATCH', '/pengajuan/$id/status',
          body: {'status': 'Disetujui'}, token: admin);
      expect(res.statusCode, 200);
      expect((await isiObjek(res))['status'], 'Disetujui');
    });

    test('mahasiswa tidak boleh menyetujui dan ditolak dengan 403', () async {
      final mhs = await masukSebagai('102022300094', 'mahasiswa123');
      final id = await ajukan(mhs);

      final res = await kirim('PATCH', '/pengajuan/$id/status',
          body: {'status': 'Disetujui'}, token: mhs);
      expect(res.statusCode, 403);
    });

    test('penolakan tanpa catatan alasan ditolak', () async {
      final mhs = await masukSebagai('102022300094', 'mahasiswa123');
      final id = await ajukan(mhs);
      final admin = await masukSebagai('admin', 'admin123');

      final res = await kirim('PATCH', '/pengajuan/$id/status',
          body: {'status': 'Ditolak'}, token: admin);
      expect(res.statusCode, 400);
    });

    test('pengajuan yang sudah diputuskan tidak bisa diubah lagi', () async {
      final mhs = await masukSebagai('102022300094', 'mahasiswa123');
      final id = await ajukan(mhs);
      final admin = await masukSebagai('admin', 'admin123');

      await kirim('PATCH', '/pengajuan/$id/status',
          body: {'status': 'Disetujui'}, token: admin);
      final res = await kirim('PATCH', '/pengajuan/$id/status',
          body: {'status': 'Ditolak', 'catatan': 'Berubah pikiran'},
          token: admin);
      expect(res.statusCode, 409);
    });

    test('mahasiswa bisa membatalkan pengajuannya sendiri', () async {
      final mhs = await masukSebagai('102022300094', 'mahasiswa123');
      final id = await ajukan(mhs);

      final res = await kirim('POST', '/pengajuan/$id/batal', token: mhs);
      expect(res.statusCode, 200);
      expect((await isiObjek(res))['status'], 'Dibatalkan');
    });

    test('ruang bebas lagi setelah pengajuan dibatalkan', () async {
      final mhs = await masukSebagai('102022300094', 'mahasiswa123');
      final id = await ajukan(mhs);
      await kirim('POST', '/pengajuan/$id/batal', token: mhs);

      final res = await kirim('POST', '/pengajuan',
          body: contohPengajuan(), token: mhs);
      expect(res.statusCode, 201);
    });
  });

  group('jadwal dan statistik', () {
    test('GET /ruang/1/jadwal menampilkan jam yang terpakai', () async {
      final mhs = await masukSebagai('102022300094', 'mahasiswa123');
      await kirim('POST', '/pengajuan',
          body: contohPengajuan(), token: mhs);

      final res = await kirim('GET', '/ruang/1/jadwal?tanggal=2026-12-10');
      expect(res.statusCode, 200);
      final isi = await isiObjek(res);
      expect(isi['terpakai'], hasLength(1));
    });

    test('statistik hanya boleh diakses pengelola', () async {
      final mhs = await masukSebagai('102022300094', 'mahasiswa123');
      expect((await kirim('GET', '/statistik', token: mhs)).statusCode, 403);

      final admin = await masukSebagai('admin', 'admin123');
      final res = await kirim('GET', '/statistik', token: admin);
      expect(res.statusCode, 200);
      expect((await isiObjek(res))['totalRuang'], 2);
    });
  });
}
