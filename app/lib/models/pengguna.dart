/// Peran menentukan tampilan dan hak akses di aplikasi.
enum Peran { mahasiswa, pengelola }

/// Akun yang sedang memakai aplikasi.
class Pengguna {
  final int id;
  final String nim;
  final String nama;
  final Peran peran;

  const Pengguna({
    required this.id,
    required this.nim,
    required this.nama,
    required this.peran,
  });

  /// Dipakai saat aplikasi dijalankan tanpa server autentikasi,
  /// misalnya pada pengujian widget.
  const Pengguna.tamu()
      : id = 0,
        nim = '-',
        nama = 'Tamu',
        peran = Peran.mahasiswa;

  bool get pengelola => peran == Peran.pengelola;

  factory Pengguna.fromJson(Map<String, dynamic> json) => Pengguna(
        id: json['id'] as int,
        nim: json['nim'] as String,
        nama: json['nama'] as String,
        peran: json['peran'] == 'pengelola' ? Peran.pengelola : Peran.mahasiswa,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nim': nim,
        'nama': nama,
        'peran': pengelola ? 'pengelola' : 'mahasiswa',
      };
}
