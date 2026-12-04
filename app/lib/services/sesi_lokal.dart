import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/pengguna.dart';

/// Menyimpan token dan identitas pengguna di penyimpanan ponsel,
/// supaya pengguna tidak perlu login ulang setiap membuka aplikasi.
class SesiLokal {
  static const _kunciToken = 'token';
  static const _kunciPengguna = 'pengguna';

  String? token;
  Pengguna? pengguna;

  bool get sudahMasuk => token != null;

  Future<void> simpan(String token, Pengguna pengguna) async {
    this.token = token;
    this.pengguna = pengguna;
    final pref = await SharedPreferences.getInstance();
    await pref.setString(_kunciToken, token);
    await pref.setString(_kunciPengguna, jsonEncode(pengguna.toJson()));
  }

  /// Membaca sesi yang tersimpan. Mengembalikan null kalau belum pernah login.
  Future<Pengguna?> pulihkan() async {
    final pref = await SharedPreferences.getInstance();
    final tokenTersimpan = pref.getString(_kunciToken);
    final penggunaTersimpan = pref.getString(_kunciPengguna);
    if (tokenTersimpan == null || penggunaTersimpan == null) return null;

    try {
      token = tokenTersimpan;
      pengguna = Pengguna.fromJson(
        jsonDecode(penggunaTersimpan) as Map<String, dynamic>,
      );
      return pengguna;
    } catch (_) {
      await hapus();
      return null;
    }
  }

  Future<void> hapus() async {
    token = null;
    pengguna = null;
    final pref = await SharedPreferences.getInstance();
    await pref.remove(_kunciToken);
    await pref.remove(_kunciPengguna);
  }
}
