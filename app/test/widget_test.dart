import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruang_pinjam/main.dart';
import 'package:ruang_pinjam/models/pengajuan.dart';
import 'package:ruang_pinjam/pages/halaman_form_pengajuan.dart';
import 'package:ruang_pinjam/pages/halaman_kelola.dart';
import 'package:ruang_pinjam/pages/halaman_pengajuan.dart';
import 'package:ruang_pinjam/widgets/kartu_ruang.dart';
import 'package:ruang_pinjam/widgets/label_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data_contoh.dart';

Widget bungkus(Widget anak) => MaterialApp(home: Scaffold(body: anak));

Pengajuan buatPengajuan({
  int id = 1,
  StatusPengajuan status = StatusPengajuan.menunggu,
  String catatan = '',
}) =>
    Pengajuan(
      id: id,
      idPemohon: 2,
      namaPemohon: 'Muhammad Alif Mikail Widayaka',
      kodeRuang: 'TULT-0604',
      tanggal: DateTime(2026, 11, 20),
      jamMulai: '08:00',
      jamSelesai: '10:00',
      keperluan: 'Rapat himpunan',
      status: status,
      catatan: catatan,
    );

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Daftar ruang', () {
    testWidgets('KartuRuang menampilkan kode, gedung, dan jenis ruang',
        (tester) async {
      await tester.pumpWidget(bungkus(KartuRuang(ruang: contohRuang)));

      expect(find.text('TULT-0604'), findsOneWidget);
      expect(find.text('TULT'), findsOneWidget);
      expect(find.text('Kelas'), findsOneWidget);
      expect(find.text('40 orang'), findsOneWidget);
    });

    testWidgets('Aplikasi memuat daftar ruang lalu bisa difilter jenis Lab',
        (tester) async {
      await tester.pumpWidget(RuangPinjamApp(service: serviceBerhasil()));

      // keadaan memuat
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      await tester.pumpAndSettle();

      expect(find.byType(NavigationDestination), findsNWidgets(3));
      expect(find.byType(KartuRuang), findsNWidgets(3));

      await tester.tap(find.text('Lab').first);
      await tester.pumpAndSettle();
      expect(find.byType(KartuRuang), findsOneWidget);
      expect(find.text('TULT-1401'), findsOneWidget);
    });

    testWidgets('Pencarian kode ruang menyaring daftar', (tester) async {
      await tester.pumpWidget(RuangPinjamApp(service: serviceBerhasil()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('cari-kode')), '1601');
      await tester.pumpAndSettle();

      expect(find.byType(KartuRuang), findsOneWidget);
      expect(find.text('TULT-1601'), findsOneWidget);
    });

    testWidgets('Keadaan gagal menampilkan tombol Coba lagi', (tester) async {
      await tester.pumpWidget(RuangPinjamApp(service: serviceGagal()));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat data ruang'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });
  });

  group('Form pengajuan', () {
    testWidgets('Form kosong memunculkan SnackBar peringatan', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: HalamanFormPengajuan()),
      );

      await tester.tap(find.text('Kirim Pengajuan'));
      await tester.pump();

      expect(find.text('Kode ruang wajib diisi'), findsOneWidget);
    });
  });

  group('Halaman masuk', () {
    testWidgets('Login dengan NIM dan sandi benar membuka halaman utama',
        (tester) async {
      await tester.pumpWidget(RuangPinjamApp(
        service: serviceBerhasil(),
        auth: authTiruan(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Masuk'), findsWidgets);

      await tester.enterText(
          find.byKey(const Key('input-nim')), '102022300094');
      await tester.enterText(
          find.byKey(const Key('input-sandi')), 'mahasiswa123');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationDestination), findsNWidgets(3));
    });

    testWidgets('Sandi salah menampilkan pesan dari server', (tester) async {
      await tester.pumpWidget(RuangPinjamApp(
        service: serviceBerhasil(),
        auth: authTiruan(),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.byKey(const Key('input-nim')), '102022300094');
      await tester.enterText(find.byKey(const Key('input-sandi')), 'salah');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('NIM atau sandi salah'), findsOneWidget);
    });

    testWidgets('Kolom kosong ditolak tanpa memanggil server', (tester) async {
      await tester.pumpWidget(RuangPinjamApp(
        service: serviceBerhasil(),
        auth: authTiruan(),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('NIM dan sandi wajib diisi'), findsOneWidget);
    });

    testWidgets('Sesi tersimpan membuat aplikasi langsung masuk',
        (tester) async {
      await tester.pumpWidget(RuangPinjamApp(
        service: serviceBerhasil(),
        auth: authTiruan(),
        penggunaAwal: contohMahasiswa,
      ));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('input-nim')), findsNothing);
      expect(find.byType(NavigationDestination), findsNWidgets(3));
    });
  });

  group('Pengajuan mahasiswa', () {
    testWidgets('Menampilkan status dan tombol batal untuk status Menunggu',
        (tester) async {
      Pengajuan? dibatalkan;

      await tester.pumpWidget(bungkus(HalamanPengajuan(
        daftar: [buatPengajuan()],
        onBatal: (p) => dibatalkan = p,
        onMuatUlang: () async {},
      )));

      expect(find.text('Menunggu'), findsOneWidget);
      expect(find.text('20 Nov 2026 · 08:00–10:00'), findsOneWidget);

      await tester.tap(find.byTooltip('Batalkan pengajuan'));
      expect(dibatalkan?.id, 1);
    });

    testWidgets('Pengajuan yang ditolak menampilkan catatan alasan',
        (tester) async {
      await tester.pumpWidget(bungkus(HalamanPengajuan(
        daftar: [
          buatPengajuan(
            status: StatusPengajuan.ditolak,
            catatan: 'Ruang dipakai agenda fakultas',
          ),
        ],
        onBatal: (_) {},
        onMuatUlang: () async {},
      )));

      expect(find.text('Ditolak'), findsOneWidget);
      expect(find.text('Ruang dipakai agenda fakultas'), findsOneWidget);
      expect(find.byTooltip('Batalkan pengajuan'), findsNothing);
    });

    testWidgets('Daftar kosong menampilkan ajakan mengajukan', (tester) async {
      await tester.pumpWidget(bungkus(HalamanPengajuan(
        daftar: const [],
        onBatal: (_) {},
        onMuatUlang: () async {},
      )));

      expect(find.text('Belum ada pengajuan'), findsOneWidget);
    });
  });

  group('Panel pengelola', () {
    testWidgets('Menyetujui pengajuan memanggil onSetujui', (tester) async {
      Pengajuan? disetujui;

      await tester.pumpWidget(bungkus(HalamanKelola(
        daftar: [buatPengajuan()],
        onMuatUlang: () async {},
        onSetujui: (p) async => disetujui = p,
        onTolak: (_, __) async {},
      )));

      expect(find.text('1 pengajuan menunggu keputusan'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Setujui'));
      await tester.pump();

      expect(disetujui?.id, 1);
    });

    testWidgets('Menolak pengajuan meminta alasan lebih dulu', (tester) async {
      String? alasanTerkirim;

      await tester.pumpWidget(bungkus(HalamanKelola(
        daftar: [buatPengajuan()],
        onMuatUlang: () async {},
        onSetujui: (_) async {},
        onTolak: (_, catatan) async => alasanTerkirim = catatan,
      )));

      await tester.tap(find.widgetWithText(OutlinedButton, 'Tolak'));
      await tester.pumpAndSettle();

      expect(find.text('Tolak pengajuan'), findsOneWidget);

      await tester.enterText(
          find.byKey(const Key('input-alasan')), 'Bentrok agenda fakultas');
      await tester.tap(find.widgetWithText(FilledButton, 'Tolak'));
      await tester.pumpAndSettle();

      expect(alasanTerkirim, 'Bentrok agenda fakultas');
    });

    testWidgets('Saringan status menyembunyikan pengajuan lain',
        (tester) async {
      await tester.pumpWidget(bungkus(HalamanKelola(
        daftar: [
          buatPengajuan(id: 1),
          buatPengajuan(id: 2, status: StatusPengajuan.disetujui),
        ],
        onMuatUlang: () async {},
        onSetujui: (_) async {},
        onTolak: (_, __) async {},
      )));

      // Saringan awal: hanya yang Menunggu
      expect(find.byType(LabelStatus), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
      await tester.pumpAndSettle();
      expect(find.byType(LabelStatus), findsNWidgets(2));
    });
  });
}
