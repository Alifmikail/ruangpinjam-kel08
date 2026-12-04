/// Status pengajuan, mengikuti status yang dipakai server.
enum StatusPengajuan { menunggu, disetujui, ditolak, dibatalkan }

const _label = {
  StatusPengajuan.menunggu: 'Menunggu',
  StatusPengajuan.disetujui: 'Disetujui',
  StatusPengajuan.ditolak: 'Ditolak',
  StatusPengajuan.dibatalkan: 'Dibatalkan',
};

extension TeksStatus on StatusPengajuan {
  String get label => _label[this]!;

  /// Status yang masih bisa dibatalkan atau diputuskan pengelola.
  bool get menunggu => this == StatusPengajuan.menunggu;
}

StatusPengajuan statusDariTeks(String? teks) {
  for (final entri in _label.entries) {
    if (entri.value.toLowerCase() == (teks ?? '').toLowerCase()) {
      return entri.key;
    }
  }
  return StatusPengajuan.menunggu;
}

/// Pengajuan peminjaman ruang.
class Pengajuan {
  final int id;
  final int idPemohon;
  final String namaPemohon;
  final String kodeRuang;
  final DateTime tanggal;
  final String jamMulai; // format HH:mm
  final String jamSelesai; // format HH:mm
  final String keperluan;
  final StatusPengajuan status;
  final String catatan;

  const Pengajuan({
    required this.kodeRuang,
    required this.tanggal,
    required this.jamMulai,
    required this.jamSelesai,
    required this.keperluan,
    this.id = 0,
    this.idPemohon = 0,
    this.namaPemohon = '',
    this.status = StatusPengajuan.menunggu,
    this.catatan = '',
  });

  Pengajuan copyWith({StatusPengajuan? status, String? catatan}) => Pengajuan(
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
        id: json['id'] as int? ?? 0,
        idPemohon: json['idPemohon'] as int? ?? 0,
        namaPemohon: json['namaPemohon'] as String? ?? '',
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
        'status': status.label,
        'catatan': catatan,
      };
}

/// Satu rentang jam yang sudah terpakai di sebuah ruang.
class JamTerpakai {
  final String jamMulai;
  final String jamSelesai;
  final String status;

  const JamTerpakai({
    required this.jamMulai,
    required this.jamSelesai,
    required this.status,
  });

  factory JamTerpakai.fromJson(Map<String, dynamic> json) => JamTerpakai(
        jamMulai: json['jamMulai'] as String,
        jamSelesai: json['jamSelesai'] as String,
        status: json['status'] as String? ?? '',
      );
}
