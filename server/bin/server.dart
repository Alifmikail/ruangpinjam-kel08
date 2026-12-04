import 'dart:io';

import 'package:ruang_pinjam_server/penyimpanan.dart';
import 'package:ruang_pinjam_server/rute.dart';
import 'package:ruang_pinjam_server/sesi.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;

/// Mengizinkan aplikasi Flutter versi web memanggil API ini.
Middleware _cors() {
  const header = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PATCH, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Origin, Content-Type, Authorization',
  };
  return (Handler lanjut) {
    return (Request req) async {
      if (req.method == 'OPTIONS') {
        return Response.ok('', headers: header);
      }
      final res = await lanjut(req);
      return res.change(headers: header);
    };
  };
}

Future<void> main(List<String> args) async {
  final data = Penyimpanan('data');
  await data.muat();

  final sesi = Sesi();

  final handler = Pipeline()
      .addMiddleware(logRequests())
      .addMiddleware(_cors())
      .addMiddleware(middlewarePengguna(sesi, data))
      .addHandler(buatRouter(data, sesi).call);

  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final server = await io.serve(handler, InternetAddress.anyIPv4, port);

  print('RuangPinjam API berjalan di http://${server.address.host}:${server.port}');
  print('Data   : ${data.daftarRuang.length} ruang, '
      '${data.daftarPengguna.length} pengguna, '
      '${data.daftarPengajuan.length} pengajuan');
  print('Akun   : admin / admin123 (pengelola)');
  print('         102022300094 / mahasiswa123 (mahasiswa)');
}
