/// Seluruh endpoint REST API RuangPinjam.
library;

import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'jadwal.dart';
import 'model.dart';
import 'penyimpanan.dart';
import 'sandi.dart';
import 'sesi.dart';

const _jsonHeader = {'content-type': 'application/json; charset=utf-8'};

Response _json(Object data, {int status = 200}) =>
    Response(status, body: jsonEncode(data), headers: _jsonHeader);

Response _pesan(String pesan, {int status = 400}) =>
    _json({'pesan': pesan}, status: status);

Future<Map<String, dynamic>?> _bacaBody(Request req) async {
  try {
    final isi = await req.readAsString();
    if (isi.trim().isEmpty) return null;
    return jsonDecode(isi) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
}

Router buatRouter(Penyimpanan data, Sesi sesi) {
  final router = Router();

  // ---------------------------------------------------------------- ruang

  // GET /ruang  -> daftar ruang, bisa disaring ?jenis= dan ?cari=
  router.get('/ruang', (Request req) {
    final jenis = req.url.queryParameters['jenis'];
    final cari = req.url.queryParameters['cari']?.toLowerCase();
    final minKapasitas =
        int.tryParse(req.url.queryParameters['minKapasitas'] ?? '');

    var hasil = data.daftarRuang;
    if (jenis != null) {
      hasil = hasil.where((r) => r['jenis'] == jenis).toList();
    }
    if (minKapasitas != null) {
      hasil = hasil
          .where((r) => (r['kapasitas'] as int) >= minKapasitas)
          .toList();
    }
    if (cari != null && cari.isNotEmpty) {
      hasil = hasil.where((r) {
        final kode = (r['kode'] as String).toLowerCase();
        final gedung = (r['gedung'] as String).toLowerCase();
        return kode.contains(cari) || gedung.contains(cari);
      }).toList();
    }
    return _json(hasil);
  });

  // GET /ruang/<id> -> satu ruang
  router.get('/ruang/<id|[0-9]+>', (Request req, String id) {
    final cari = int.parse(id);
    for (final r in data.daftarRuang) {
      if (r['id'] == cari) return _json(r);
    }
    return _pesan('Ruang dengan id $id tidak ditemukan', status: 404);
  });

  // GET /ruang/<id>/jadwal?tanggal=2026-12-10 -> jam yang sudah terpakai
  router.get('/ruang/<id|[0-9]+>/jadwal', (Request req, String id) {
    final cari = int.parse(id);
    Map<String, dynamic>? ruang;
    for (final r in data.daftarRuang) {
      if (r['id'] == cari) ruang = r;
    }
    if (ruang == null) {
      return _pesan('Ruang dengan id $id tidak ditemukan', status: 404);
    }

    final teksTanggal = req.url.queryParameters['tanggal'];
    final tanggal =
        DateTime.tryParse(teksTanggal ?? '') ?? DateTime.now();

    return _json({
      'kodeRuang': ruang['kode'],
      'tanggal': hariSaja(tanggal).toIso8601String(),
      'terpakai': jamTerpakai(
        data.daftarPengajuan,
        ruang['kode'] as String,
        tanggal,
      ),
    });
  });

  // GET /gedung -> daftar gedung dan jumlah ruangnya
  router.get('/gedung', (Request req) {
    final hitung = <String, int>{};
    for (final r in data.daftarRuang) {
      final g = r['gedung'] as String;
      hitung[g] = (hitung[g] ?? 0) + 1;
    }
    final hasil = hitung.entries
        .map((e) => {'gedung': e.key, 'jumlahRuang': e.value})
        .toList();
    return _json(hasil);
  });

  // ----------------------------------------------------------------- auth

  // POST /auth/daftar -> buat akun mahasiswa baru
  router.post('/auth/daftar', (Request req) async {
    final body = await _bacaBody(req);
    if (body == null) return _pesan('Body JSON tidak terbaca');

    final nim = (body['nim'] as String? ?? '').trim();
    final nama = (body['nama'] as String? ?? '').trim();
    final sandi = body['sandi'] as String? ?? '';

    if (nim.isEmpty || nama.isEmpty) {
      return _pesan('NIM dan nama wajib diisi');
    }
    if (sandi.length < 6) {
      return _pesan('Sandi minimal 6 karakter');
    }
    if (data.cariPenggunaNim(nim) != null) {
      return _pesan('NIM $nim sudah terdaftar', status: 409);
    }

    final pengguna = Pengguna(
      id: data.idPenggunaBerikutnya,
      nim: nim,
      nama: nama,
      sandiHash: hashSandi(sandi),
      peran: Peran.mahasiswa,
    );
    data.daftarPengguna.add(pengguna);
    await data.simpanPengguna();

    return _json({
      'token': sesi.masuk(pengguna),
      'pengguna': pengguna.toPublik(),
    }, status: 201);
  });

  // POST /auth/masuk -> login
  router.post('/auth/masuk', (Request req) async {
    final body = await _bacaBody(req);
    if (body == null) return _pesan('Body JSON tidak terbaca');

    final nim = (body['nim'] as String? ?? '').trim();
    final sandi = body['sandi'] as String? ?? '';

    final pengguna = data.cariPenggunaNim(nim);
    if (pengguna == null || !sandiCocok(sandi, pengguna.sandiHash)) {
      return _pesan('NIM atau sandi salah', status: 401);
    }

    return _json({
      'token': sesi.masuk(pengguna),
      'pengguna': pengguna.toPublik(),
    });
  });

  // GET /auth/saya -> identitas pengguna yang sedang login
  router.get('/auth/saya', (Request req) {
    final pengguna = penggunaAktif(req);
    if (pengguna == null) return _pesan('Perlu login', status: 401);
    return _json(pengguna.toPublik());
  });

  // POST /auth/keluar -> hapus token sesi
  router.post('/auth/keluar', (Request req) {
    final token = tokenDariHeader(req);
    if (token != null) sesi.keluar(token);
    return _json({'pesan': 'Berhasil keluar'});
  });

  // ------------------------------------------------------------ pengajuan

  // GET /pengajuan -> mahasiswa melihat miliknya, pengelola melihat semua
  router.get('/pengajuan', (Request req) {
    final pengguna = penggunaAktif(req);
    if (pengguna == null) return _pesan('Perlu login', status: 401);

    final hasil = pengguna.peran == Peran.pengelola
        ? data.daftarPengajuan
        : data.daftarPengajuan
            .where((p) => p.idPemohon == pengguna.id)
            .toList();

    final urut = [...hasil]..sort((a, b) => b.id.compareTo(a.id));
    return _json(urut.map((p) => p.toJson()).toList());
  });

  // POST /pengajuan -> ajukan peminjaman, ditolak kalau jadwalnya bentrok
  router.post('/pengajuan', (Request req) async {
    final pengguna = penggunaAktif(req);
    if (pengguna == null) return _pesan('Perlu login', status: 401);

    final body = await _bacaBody(req);
    if (body == null) return _pesan('Body JSON tidak terbaca');

    final kodeRuang = (body['kodeRuang'] as String? ?? '').trim();
    final keperluan = (body['keperluan'] as String? ?? '').trim();
    final tanggal = DateTime.tryParse(body['tanggal'] as String? ?? '');

    if (kodeRuang.isEmpty) return _pesan('Kode ruang wajib diisi');
    if (tanggal == null) return _pesan('Tanggal tidak terbaca');
    if (keperluan.isEmpty) return _pesan('Keperluan wajib diisi');

    final baru = Pengajuan(
      id: data.idPengajuanBerikutnya,
      idPemohon: pengguna.id,
      namaPemohon: pengguna.nama,
      kodeRuang: kodeRuang,
      tanggal: tanggal,
      jamMulai: body['jamMulai'] as String? ?? '',
      jamSelesai: body['jamSelesai'] as String? ?? '',
      keperluan: keperluan,
    );

    final periksa = periksaPengajuan(baru, data.daftarPengajuan);
    if (!periksa.boleh) {
      return _json({
        'pesan': periksa.pesan,
        'bentrokDengan': periksa.bentrokDengan?.toJson(),
      }, status: 409);
    }

    data.daftarPengajuan.add(baru);
    await data.simpanPengajuan();
    return _json(baru.toJson(), status: 201);
  });

  // PATCH /pengajuan/<id>/status -> pengelola menyetujui atau menolak
  router.patch('/pengajuan/<id|[0-9]+>/status', (Request req, String id) async {
    final pengguna = penggunaAktif(req);
    if (pengguna == null) return _pesan('Perlu login', status: 401);
    if (pengguna.peran != Peran.pengelola) {
      return _pesan('Hanya pengelola yang boleh mengubah status', status: 403);
    }

    final pengajuan = data.cariPengajuan(int.parse(id));
    if (pengajuan == null) {
      return _pesan('Pengajuan $id tidak ditemukan', status: 404);
    }
    if (pengajuan.status != StatusPengajuan.menunggu) {
      return _pesan(
        'Pengajuan ini sudah ${teksStatus(pengajuan.status).toLowerCase()}',
        status: 409,
      );
    }

    final body = await _bacaBody(req);
    if (body == null) return _pesan('Body JSON tidak terbaca');

    final status = statusDariTeks(body['status'] as String?);
    if (status != StatusPengajuan.disetujui &&
        status != StatusPengajuan.ditolak) {
      return _pesan('Status hanya boleh Disetujui atau Ditolak');
    }

    final catatan = (body['catatan'] as String? ?? '').trim();
    if (status == StatusPengajuan.ditolak && catatan.isEmpty) {
      return _pesan('Penolakan harus disertai catatan alasan');
    }

    // Saat menyetujui, pastikan jadwalnya belum diambil pengajuan lain
    // yang sudah disetujui lebih dulu.
    if (status == StatusPengajuan.disetujui) {
      final sudahDisetujui = data.daftarPengajuan
          .where((p) => p.status == StatusPengajuan.disetujui)
          .toList();
      final periksa = periksaPengajuan(pengajuan, sudahDisetujui);
      if (!periksa.boleh) {
        return _json({
          'pesan': 'Tidak bisa disetujui: ${periksa.pesan}',
          'bentrokDengan': periksa.bentrokDengan?.toJson(),
        }, status: 409);
      }
    }

    final diubah = pengajuan.salin(status: status, catatan: catatan);
    data.gantiPengajuan(diubah);
    await data.simpanPengajuan();
    return _json(diubah.toJson());
  });

  // POST /pengajuan/<id>/batal -> mahasiswa membatalkan pengajuannya
  router.post('/pengajuan/<id|[0-9]+>/batal', (Request req, String id) async {
    final pengguna = penggunaAktif(req);
    if (pengguna == null) return _pesan('Perlu login', status: 401);

    final pengajuan = data.cariPengajuan(int.parse(id));
    if (pengajuan == null) {
      return _pesan('Pengajuan $id tidak ditemukan', status: 404);
    }
    if (pengajuan.idPemohon != pengguna.id) {
      return _pesan('Ini bukan pengajuan Anda', status: 403);
    }
    if (pengajuan.status != StatusPengajuan.menunggu) {
      return _pesan(
        'Hanya pengajuan berstatus Menunggu yang bisa dibatalkan',
        status: 409,
      );
    }

    final diubah = pengajuan.salin(
      status: StatusPengajuan.dibatalkan,
      catatan: 'Dibatalkan oleh pemohon',
    );
    data.gantiPengajuan(diubah);
    await data.simpanPengajuan();
    return _json(diubah.toJson());
  });

  // GET /statistik -> ringkasan untuk pengelola
  router.get('/statistik', (Request req) {
    final pengguna = penggunaAktif(req);
    if (pengguna == null) return _pesan('Perlu login', status: 401);
    if (pengguna.peran != Peran.pengelola) {
      return _pesan('Hanya untuk pengelola', status: 403);
    }

    final hitung = <String, int>{
      for (final s in StatusPengajuan.values) teksStatus(s): 0,
    };
    for (final p in data.daftarPengajuan) {
      final kunci = teksStatus(p.status);
      hitung[kunci] = (hitung[kunci] ?? 0) + 1;
    }

    return _json({
      'totalRuang': data.daftarRuang.length,
      'totalPengguna': data.daftarPengguna.length,
      'totalPengajuan': data.daftarPengajuan.length,
      'perStatus': hitung,
    });
  });

  return router;
}
