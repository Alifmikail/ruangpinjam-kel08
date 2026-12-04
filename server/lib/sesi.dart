/// Penyimpan sesi login di memori server.
library;

import 'package:shelf/shelf.dart';

import 'model.dart';
import 'penyimpanan.dart';
import 'sandi.dart';

/// Kunci context shelf tempat data pengguna yang sudah login disimpan.
const kunciPengguna = 'pengguna';

class Sesi {
  /// token -> id pengguna
  final Map<String, int> _aktif = {};

  String masuk(Pengguna pengguna) {
    final token = buatToken();
    _aktif[token] = pengguna.id;
    return token;
  }

  void keluar(String token) => _aktif.remove(token);

  int? idDariToken(String token) => _aktif[token];
}

/// Mengambil token dari header "Authorization: Bearer <token>".
String? tokenDariHeader(Request req) {
  final header = req.headers['authorization'];
  if (header == null) return null;
  final bagian = header.split(' ');
  if (bagian.length != 2 || bagian[0].toLowerCase() != 'bearer') return null;
  return bagian[1].trim();
}

/// Middleware yang menempelkan pengguna ke context bila tokennya sah.
/// Permintaan tanpa token tetap diteruskan; rute yang butuh login
/// memakai [wajibLogin] untuk menolaknya.
Middleware middlewarePengguna(Sesi sesi, Penyimpanan data) {
  return (Handler lanjut) {
    return (Request req) {
      final token = tokenDariHeader(req);
      if (token == null) return lanjut(req);

      final id = sesi.idDariToken(token);
      if (id == null) return lanjut(req);

      final pengguna = data.cariPenggunaId(id);
      if (pengguna == null) return lanjut(req);

      return lanjut(req.change(context: {kunciPengguna: pengguna}));
    };
  };
}

/// Pengguna yang sedang login, atau null kalau belum.
Pengguna? penggunaAktif(Request req) =>
    req.context[kunciPengguna] as Pengguna?;
