/// Model data sisi server RuangPinjam.
library;

/// Peran pengguna aplikasi.
/// - [mahasiswa] mengajukan peminjaman
/// - [pengelola] menyetujui atau menolak pengajuan
enum Peran { mahasiswa, pengelola }

Peran peranDariTeks(String? teks) =>
    teks == 'pengelola' ? Peran.pengelola : Peran.mahasiswa;

String teksPeran(Peran peran) =>
    peran == Peran.pengelola ? 'pengelola' : 'mahasiswa';

/// Status pengajuan peminjaman.
enum StatusPengajuan { menunggu, disetujui, ditolak, dibatalkan }

const _labelStatus = {
  StatusPengajuan.menunggu: 'Menunggu',
  StatusPengajuan.disetujui: 'Disetujui',
  StatusPengajuan.ditolak: 'Ditolak',
  StatusPengajuan.dibatalkan: 'Dibatalkan',
};

String teksStatus(StatusPengajuan status) => _labelStatus[status]!;

StatusPengajuan statusDariTeks(String? teks) {
  for (final entri in _labelStatus.entries) {
    if (entri.value.toLowerCase() == (teks ?? '').toLowerCase()) {
      return entri.key;
    }
  }
  return StatusPengajuan.menunggu;
}

/// Akun pengguna. [sandiHash] disimpan sebagai hash, bukan sandi asli.
class Pengguna {
  final int id;
  final String nim;
  final String nama;
  final String sandiHash;
  final Peran peran;

  const Pengguna({
    required this.id,
    required this.nim,
    required this.nama,
    required this.sandiHash,
    required this.peran,
  });

  factory Pengguna.fromJson(Map<String, dynamic> json) => Pengguna(
        id: json['id'] as int,
        nim: json['nim'] as String,
        nama: json['nama'] as String,
        sandiHash: json['sandiHash'] as String,
        peran: peranDariTeks(json['peran'] as String?),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nim': nim,
        'nama': nama,
        'sandiHash': sandiHash,
        'peran': teksPeran(peran),
      };

  /// Bentuk aman untuk dikirim ke aplikasi: tanpa hash sandi.
  Map<String, dynamic> toPublik() => {
        'id': id,
        'nim': nim,
        'nama': nama,
        'peran': teksPeran(peran),
      };
}

/// Pengajuan peminjaman satu ruang pada rentang jam tertentu.
class Pengajuan {
  final int id;
  final int idPemohon;
  final String namaPemohon;
  final String kodeRuang;
  final DateTime tanggal;
  final String jamMulai; // HH:mm
  final String jamSelesai; // HH:mm
  final String keperluan;
  final StatusPengajuan status;
  final String catatan;

  const Pengajuan({
    required this.id,
    required this.idPemohon,
    required this.namaPemohon,
    required this.kodeRuang,
    required this.tanggal,
    required this.jamMulai,
    required this.jamSelesai,
    required this.keperluan,
    this.status = StatusPengajuan.menunggu,
    this.catatan = '',
  });

  Pengajuan salin({StatusPengajuan? status, String? catatan}) => Pengajuan(
        id: id,
        idPemohon: idPemohon,
        namaPemohon: namaPemohon,
        kodeRuang: kodeRuang,
        tanggal: tanggal,
        jamMulai: jamMulai,
        jamSelesai: jamSelesai,
        keperluan: keperluan,
        status: status ?? this.status,
        catatan: catatan ?? this.catatan,
      );

  factory Pengajuan.fromJson(Map<String, dynamic> json) => Pengajuan(
        id: json['id'] as int,
        idPemohon: json['idPemohon'] as int? ?? 0,
        namaPemohon: json['namaPemohon'] as String? ?? '-',
        kodeRuang: json['kodeRuang'] as String,
        tanggal: DateTime.parse(json['tanggal'] as String),
        jamMulai: json['jamMulai'] as String,
        jamSelesai: json['jamSelesai'] as String,
        keperluan: json['keperluan'] as String? ?? '',
        status: statusDariTeks(json['status'] as String?),
        catatan: json['catatan'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'idPemohon': idPemohon,
        'namaPemohon': namaPemohon,
        'kodeRuang': kodeRuang,
        'tanggal': tanggal.toIso8601String(),
        'jamMulai': jamMulai,
        'jamSelesai': jamSelesai,
        'keperluan': keperluan,
        'status': teksStatus(status),
        'catatan': catatan,
      };
}
