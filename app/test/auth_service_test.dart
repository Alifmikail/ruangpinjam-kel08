import 'package:flutter_test/flutter_test.dart';
import 'package:ruang_pinjam/models/pengguna.dart';
import 'package:ruang_pinjam/services/galat_api.dart';
import 'package:ruang_pinjam/services/sesi_lokal.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data_contoh.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthService', () {
    test('login benar mengembalikan pengguna dan menyimpan token', () async {
      final auth = authTiruan();
      final pengguna = await auth.masuk('102022300094', 'mahasiswa123');

      expect(pengguna.nim, '102022300094');
      expect(pengguna.pengelola, isFalse);
      expect(auth.sesi.token, 'token-tes');
      expect(auth.sesi.sudahMasuk, isTrue);
    });

    test('login salah melempar GalatApi berisi pesan server', () async {
      final auth = authTiruan();

      expect(
        auth.masuk('102022300094', 'salah'),
        throwsA(isA<GalatApi>()
            .having((e) => e.kode, 'kode', 401)
            .having((e) => e.pesan, 'pesan', 'NIM atau sandi salah')),
      );
    });

    test('pendaftaran NIM baru berhasil dan langsung login', () async {
      final auth = authTiruan();
      final pengguna = await auth.daftar('102022300999', 'Mahasiswa Baru', 'rahasia123');

      expect(pengguna.nama, 'Mahasiswa Baru');
      expect(auth.sesi.token, 'token-baru');
    });

    test('pendaftaran NIM yang sudah ada ditolak', () async {
      final auth = authTiruan();

      expect(
        auth.daftar('102022300094', 'Tiruan', 'rahasia123'),
        throwsA(isA<GalatApi>().having((e) => e.kode, 'kode', 409)),
      );
    });

    test('keluar menghapus token dari sesi', () async {
      final auth = authTiruan();
      await auth.masuk('102022300094', 'mahasiswa123');
      await auth.keluar();

      expect(auth.sesi.sudahMasuk, isFalse);
      expect(auth.sesi.pengguna, isNull);
    });

    test('pengelola login dikenali perannya', () async {
      final auth = authTiruan(
        nimBenar: 'admin',
        sandiBenar: 'admin123',
        pengguna: contohPengelola,
      );
      final pengguna = await auth.masuk('admin', 'admin123');

      expect(pengguna.pengelola, isTrue);
    });
  });

  group('SesiLokal', () {
    test('sesi yang disimpan bisa dipulihkan setelah aplikasi dibuka ulang',
        () async {
      final sesiPertama = SesiLokal();
      await sesiPertama.simpan('token-abc', contohMahasiswa);

      // Objek baru meniru aplikasi yang baru dijalankan lagi.
      final sesiKedua = SesiLokal();
      final pengguna = await sesiKedua.pulihkan();

      expect(pengguna?.nim, '102022300094');
      expect(sesiKedua.token, 'token-abc');
    });

    test('tanpa sesi tersimpan, pulihkan mengembalikan null', () async {
      expect(await SesiLokal().pulihkan(), isNull);
    });

    test('hapus membuat sesi tidak bisa dipulihkan lagi', () async {
      final sesi = SesiLokal();
      await sesi.simpan('token-abc', contohMahasiswa);
      await sesi.hapus();

      expect(await SesiLokal().pulihkan(), isNull);
    });

    test('data rusak di penyimpanan tidak membuat aplikasi gagal', () async {
      SharedPreferences.setMockInitialValues({
        'token': 'token-abc',
        'pengguna': 'bukan json',
      });

      expect(await SesiLokal().pulihkan(), isNull);
    });
  });

  group('Pengguna', () {
    test('peran pengelola dikenali dari JSON', () {
      final p = Pengguna.fromJson({
        'id': 1,
        'nim': 'admin',
        'nama': 'Pengelola',
        'peran': 'pengelola',
      });
      expect(p.pengelola, isTrue);
    });

    test('peran selain pengelola dianggap mahasiswa', () {
      final p = Pengguna.fromJson({
        'id': 2,
        'nim': '102022300094',
        'nama': 'Alif',
        'peran': 'entah',
      });
      expect(p.peran, Peran.mahasiswa);
    });

    test('toJson lalu fromJson menghasilkan data yang sama', () {
      final balik = Pengguna.fromJson(contohPengelola.toJson());
      expect(balik.nim, contohPengelola.nim);
      expect(balik.pengelola, isTrue);
    });
  });
}
