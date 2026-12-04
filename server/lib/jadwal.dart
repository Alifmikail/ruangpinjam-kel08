/// Aturan jadwal peminjaman: penguraian jam dan pemeriksaan bentrok.
library;

import 'model.dart';

/// Mengubah "07:30" menjadi jumlah menit sejak tengah malam (450).
/// Melempar [FormatException] kalau formatnya bukan HH:mm yang masuk akal.
int menitDariJam(String jam) {
  final bagian = jam.split(':');
  if (bagian.length != 2) {
    throw FormatException('Format jam harus HH:mm, bukan "$jam"');
  }
  final j = int.tryParse(bagian[0]);
  final m = int.tryParse(bagian[1]);
  if (j == null || m == null || j < 0 || j > 23 || m < 0 || m > 59) {
    throw FormatException('Jam "$jam" di luar rentang yang wajar');
  }
  return j * 60 + m;
}

/// Hanya bagian tanggalnya, supaya dua waktu di hari sama bisa dibandingkan.
DateTime hariSaja(DateTime t) => DateTime(t.year, t.month, t.day);

/// Status yang masih "memegang" ruang. Pengajuan yang ditolak atau
/// dibatalkan tidak lagi menghalangi orang lain memakai ruang itu.
bool masihMemegangRuang(StatusPengajuan status) =>
    status == StatusPengajuan.menunggu || status == StatusPengajuan.disetujui;

/// Dua rentang jam bertabrakan kalau saling menimpa.
/// Bersentuhan di ujung (10:00-12:00 lalu 12:00-14:00) tidak dihitung bentrok.
bool jamBertabrakan(
  String mulaiA,
  String selesaiA,
  String mulaiB,
  String selesaiB,
) {
  final a1 = menitDariJam(mulaiA);
  final a2 = menitDariJam(selesaiA);
  final b1 = menitDariJam(mulaiB);
  final b2 = menitDariJam(selesaiB);
  return a1 < b2 && b1 < a2;
}

/// Hasil pemeriksaan sebuah pengajuan sebelum disimpan.
class HasilPeriksa {
  final bool boleh;
  final String pesan;

  /// Pengajuan lain yang menghalangi, kalau ada.
  final Pengajuan? bentrokDengan;

  const HasilPeriksa.boleh()
      : boleh = true,
        pesan = '',
        bentrokDengan = null;

  const HasilPeriksa.tolak(this.pesan, {this.bentrokDengan}) : boleh = false;
}

/// Memeriksa satu pengajuan terhadap daftar pengajuan yang sudah ada.
///
/// Urutan pemeriksaan: format jam, urutan jam, lalu bentrok dengan
/// pengajuan lain di ruang dan tanggal yang sama.
HasilPeriksa periksaPengajuan(
  Pengajuan baru,
  List<Pengajuan> sudahAda,
) {
  final int mulai;
  final int selesai;
  try {
    mulai = menitDariJam(baru.jamMulai);
    selesai = menitDariJam(baru.jamSelesai);
  } on FormatException catch (e) {
    return HasilPeriksa.tolak(e.message);
  }

  if (selesai <= mulai) {
    return const HasilPeriksa.tolak(
      'Jam selesai harus lebih besar dari jam mulai',
    );
  }

  final tanggalBaru = hariSaja(baru.tanggal);

  for (final lama in sudahAda) {
    if (lama.id == baru.id) continue;
    if (lama.kodeRuang != baru.kodeRuang) continue;
    if (!masihMemegangRuang(lama.status)) continue;
    if (hariSaja(lama.tanggal) != tanggalBaru) continue;

    if (jamBertabrakan(
      baru.jamMulai,
      baru.jamSelesai,
      lama.jamMulai,
      lama.jamSelesai,
    )) {
      return HasilPeriksa.tolak(
        'Ruang ${baru.kodeRuang} sudah dipakai '
        '${lama.jamMulai}-${lama.jamSelesai} pada tanggal itu',
        bentrokDengan: lama,
      );
    }
  }

  return const HasilPeriksa.boleh();
}

/// Daftar rentang jam yang sudah terpakai di satu ruang pada satu tanggal.
/// Dipakai aplikasi untuk menampilkan jam yang tidak bisa dipilih.
List<Map<String, String>> jamTerpakai(
  List<Pengajuan> semua,
  String kodeRuang,
  DateTime tanggal,
) {
  final hari = hariSaja(tanggal);
  final hasil = semua
      .where((p) =>
          p.kodeRuang == kodeRuang &&
          masihMemegangRuang(p.status) &&
          hariSaja(p.tanggal) == hari)
      .map((p) => {
            'jamMulai': p.jamMulai,
            'jamSelesai': p.jamSelesai,
            'status': teksStatus(p.status),
          })
      .toList();

  hasil.sort((a, b) =>
      menitDariJam(a['jamMulai']!).compareTo(menitDariJam(b['jamMulai']!)));
  return hasil;
}
