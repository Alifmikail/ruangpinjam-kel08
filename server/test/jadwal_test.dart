import 'package:ruang_pinjam_server/jadwal.dart';
import 'package:ruang_pinjam_server/model.dart';
import 'package:ruang_pinjam_server/sandi.dart';
import 'package:test/test.dart';

Pengajuan buat({
  int id = 1,
  String kodeRuang = 'TULT-0604',
  String tanggal = '2026-12-10',
  String jamMulai = '10:00',
  String jamSelesai = '12:00',
  StatusPengajuan status = StatusPengajuan.menunggu,
}) {
  return Pengajuan(
    id: id,
    idPemohon: 2,
    namaPemohon: 'Alif',
    kodeRuang: kodeRuang,
    tanggal: DateTime.parse(tanggal),
    jamMulai: jamMulai,
    jamSelesai: jamSelesai,
    keperluan: 'Rapat kelompok',
    status: status,
  );
}

void main() {
  group('menitDariJam', () {
    test('mengubah HH:mm menjadi menit', () {
      expect(menitDariJam('00:00'), 0);
      expect(menitDariJam('07:30'), 450);
      expect(menitDariJam('23:59'), 1439);
    });

    test('menolak format yang salah', () {
      expect(() => menitDariJam('7.30'), throwsFormatException);
      expect(() => menitDariJam('25:00'), throwsFormatException);
      expect(() => menitDariJam('10:75'), throwsFormatException);
    });
  });

  group('jamBertabrakan', () {
    test('rentang yang saling menimpa dianggap bentrok', () {
      expect(jamBertabrakan('10:00', '12:00', '11:00', '13:00'), isTrue);
      expect(jamBertabrakan('10:00', '12:00', '09:00', '11:00'), isTrue);
      expect(jamBertabrakan('10:00', '12:00', '10:30', '11:30'), isTrue);
    });

    test('rentang yang hanya bersentuhan di ujung tidak bentrok', () {
      expect(jamBertabrakan('10:00', '12:00', '12:00', '14:00'), isFalse);
      expect(jamBertabrakan('10:00', '12:00', '08:00', '10:00'), isFalse);
    });
  });

  group('periksaPengajuan', () {
    test('pengajuan pertama selalu diterima', () {
      expect(periksaPengajuan(buat(), []).boleh, isTrue);
    });

    test('menolak jam selesai yang lebih awal dari jam mulai', () {
      final hasil = periksaPengajuan(
        buat(jamMulai: '14:00', jamSelesai: '12:00'),
        [],
      );
      expect(hasil.boleh, isFalse);
      expect(hasil.pesan, contains('lebih besar'));
    });

    test('menolak jadwal yang bentrok di ruang dan tanggal sama', () {
      final lama = buat(id: 1, jamMulai: '10:00', jamSelesai: '12:00');
      final hasil = periksaPengajuan(
        buat(id: 2, jamMulai: '11:00', jamSelesai: '13:00'),
        [lama],
      );
      expect(hasil.boleh, isFalse);
      expect(hasil.bentrokDengan?.id, 1);
    });

    test('ruang berbeda pada jam sama tetap boleh', () {
      final lama = buat(id: 1, kodeRuang: 'TULT-0605');
      expect(periksaPengajuan(buat(id: 2), [lama]).boleh, isTrue);
    });

    test('tanggal berbeda pada jam sama tetap boleh', () {
      final lama = buat(id: 1, tanggal: '2026-12-11');
      expect(periksaPengajuan(buat(id: 2), [lama]).boleh, isTrue);
    });

    test('pengajuan yang ditolak tidak lagi menghalangi', () {
      final lama = buat(id: 1, status: StatusPengajuan.ditolak);
      expect(periksaPengajuan(buat(id: 2), [lama]).boleh, isTrue);
    });

    test('pengajuan yang dibatalkan tidak lagi menghalangi', () {
      final lama = buat(id: 1, status: StatusPengajuan.dibatalkan);
      expect(periksaPengajuan(buat(id: 2), [lama]).boleh, isTrue);
    });

    test('pengajuan tidak bentrok dengan dirinya sendiri', () {
      final satu = buat(id: 7);
      expect(periksaPengajuan(satu, [satu]).boleh, isTrue);
    });
  });

  group('jamTerpakai', () {
    test('mengurutkan jam terpakai dari paling pagi', () {
      final semua = [
        buat(id: 1, jamMulai: '13:00', jamSelesai: '15:00'),
        buat(id: 2, jamMulai: '08:00', jamSelesai: '10:00'),
        buat(id: 3, jamMulai: '10:00', jamSelesai: '12:00'),
      ];
      final hasil =
          jamTerpakai(semua, 'TULT-0604', DateTime.parse('2026-12-10'));
      expect(hasil.map((e) => e['jamMulai']), ['08:00', '10:00', '13:00']);
    });

    test('tidak menghitung pengajuan yang sudah dibatalkan', () {
      final semua = [
        buat(id: 1, status: StatusPengajuan.dibatalkan),
      ];
      final hasil =
          jamTerpakai(semua, 'TULT-0604', DateTime.parse('2026-12-10'));
      expect(hasil, isEmpty);
    });
  });

  group('sandi', () {
    test('hash tidak sama dengan sandi aslinya', () {
      expect(hashSandi('rahasia123'), isNot('rahasia123'));
    });

    test('sandi yang benar cocok dengan hashnya', () {
      final hash = hashSandi('rahasia123');
      expect(sandiCocok('rahasia123', hash), isTrue);
      expect(sandiCocok('salah', hash), isFalse);
    });

    test('token selalu berbeda setiap dibuat', () {
      expect(buatToken(), isNot(buatToken()));
      expect(buatToken().length, 32);
    });
  });
}
