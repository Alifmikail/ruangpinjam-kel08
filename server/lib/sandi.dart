/// Pengamanan sandi dan pembuatan token sesi.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Garam tetap supaya hash tidak bisa dicocokkan langsung dengan tabel umum.
/// Untuk aplikasi sungguhan, garam sebaiknya acak per pengguna.
const _garam = 'ruangpinjam-kel08';

/// Sandi tidak pernah disimpan apa adanya, hanya hash SHA-256 nya.
String hashSandi(String sandi) =>
    sha256.convert(utf8.encode('$_garam:$sandi')).toString();

bool sandiCocok(String sandi, String hash) => hashSandi(sandi) == hash;

final _acak = Random.secure();

/// Token sesi acak 32 karakter heksadesimal.
String buatToken() {
  final angka = List<int>.generate(16, (_) => _acak.nextInt(256));
  return angka.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
