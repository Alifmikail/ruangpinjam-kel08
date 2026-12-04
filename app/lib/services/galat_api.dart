/// Kesalahan yang berasal dari server, lengkap dengan pesan yang bisa
/// langsung ditampilkan ke pengguna.
class GalatApi implements Exception {
  final String pesan;
  final int kode;

  /// Pengajuan lain yang membuat jadwal bentrok, kalau kode 409.
  final Map<String, dynamic>? bentrokDengan;

  const GalatApi(this.pesan, {this.kode = 0, this.bentrokDengan});

  bool get bentrok => kode == 409;

  @override
  String toString() => pesan;
}
