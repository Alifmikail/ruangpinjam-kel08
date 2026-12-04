# RuangPinjam — Peminjaman Ruang dan Lab

Proyek Pengembangan Aplikasi Bergerak (BBK4DBB3)

| | |
|---|---|
| **Kelompok** | Kelompok 08 (dikerjakan individu) |
| **Tema** | Proyek 2: RuangPinjam (peminjaman ruang dan lab) |
| **Aplikasi** | Flutter (`app/`) + REST API Dart shelf (`server/`) |
| **UTS** | Daftar ruang, detail, form pengajuan, status — lihat [Pemenuhan fitur UTS](#pemenuhan-fitur-uts) |
| **Tugas Besar** | Autentikasi, peran pengguna, alur persetujuan, validasi bentrok jadwal — lihat [Pengembangan Tugas Besar](#pengembangan-tugas-besar) |

## Anggota

| Nama | NIM | Tugas |
|---|---|---|
| Muhammad Alif Mikail Widayaka | 102022300094 | Seluruh pengerjaan (individu): server API, aplikasi Flutter, test, README, video demo |

## Video demo

https://drive.google.com/file/d/1uZ1bwI5jZaNgTvdpe9Z5J7JUwlbsC-uh/view?usp=sharing

> Video di atas merekam versi UTS. Seluruh fitur Tugas Besar sudah diuji di emulator Android
> (lihat Tangkapan layar); video demo versi Tugas Besar menyusul.

---

## Pengembangan Tugas Besar

Tugas Besar melanjutkan basis UTS, bukan membangun ulang. Empat hal yang ditambahkan:

### 1. Autentikasi dan peran pengguna

Aplikasi sekarang punya dua sisi. Mahasiswa mengajukan peminjaman, pengelola memutuskan.

- Pendaftaran dan login lewat `POST /auth/daftar` dan `POST /auth/masuk`
- Sandi tidak pernah disimpan apa adanya, hanya hash SHA-256 bergaram (`server/lib/sandi.dart:14`)
- Server membalas token sesi acak 32 karakter (`server/lib/sandi.dart:22`), dikirim di header `Authorization: Bearer <token>`
- Token disimpan di ponsel dengan `shared_preferences`, sehingga pengguna tidak perlu login ulang setiap membuka aplikasi (`app/lib/services/sesi_lokal.dart:27`)
- Endpoint yang butuh login diproteksi middleware (`server/lib/sesi.dart:40`)

Akun bawaan untuk mencoba aplikasi, dibuat otomatis saat server pertama kali dinyalakan (`server/lib/penyimpanan.dart:59`):

| Peran | NIM | Sandi |
|---|---|---|
| Pengelola | `admin` | `admin123` |
| Mahasiswa | `102022300094` | `mahasiswa123` |

### 2. Alur persetujuan yang utuh

Siklus pengajuan sekarang lengkap: **Menunggu → Disetujui / Ditolak / Dibatalkan**.

- Pengelola melihat semua pengajuan di tab Kelola, lengkap dengan saringan status (`app/lib/pages/halaman_kelola.dart:9`)
- Menyetujui langsung, atau menolak dengan catatan alasan yang wajib diisi (`app/lib/pages/halaman_kelola.dart:36`)
- Mahasiswa hanya melihat pengajuannya sendiri, dan bisa membatalkan selama statusnya masih Menunggu (`app/lib/pages/halaman_utama.dart:93`)
- Pengajuan yang sudah diputuskan tidak bisa diubah lagi, supaya riwayatnya tidak kacau

### 3. Validasi bentrok jadwal

Ini logika inti tema peminjaman ruang. Sebelumnya server menerima pengajuan apa pun.

- Dua peminjaman dianggap bentrok kalau ruang, tanggal, dan rentang jamnya saling menimpa (`server/lib/jadwal.dart:31`)
- Jam yang hanya bersentuhan di ujung, misalnya 10:00–12:00 lalu 12:00–14:00, **tidak** dihitung bentrok
- Pengajuan yang sudah Ditolak atau Dibatalkan melepas ruangnya kembali (`server/lib/jadwal.dart:64`)
- Saat bentrok, server membalas `409` beserta pengajuan yang menghalangi, dan aplikasi menampilkan pesannya di SnackBar
- Pemeriksaan diulang saat pengelola menyetujui, supaya dua pengajuan yang sama-sama Menunggu tidak bisa disetujui keduanya
- `GET /ruang/<id>/jadwal?tanggal=` memberi daftar jam yang sudah terpakai (`server/lib/jadwal.dart:110`)

### 4. Data tidak lagi hilang saat server mati

Sebelumnya pengajuan hanya disimpan di memori. Sekarang pengguna dan pengajuan ditulis ke berkas JSON di `server/data/` (`server/lib/penyimpanan.dart:27`), dan server dipecah dari satu berkas menjadi enam modul yang bisa diuji terpisah.

### Rencana lanjutan

- [ ] Kalender ketersediaan ruang memakai `table_calendar`
- [ ] Notifikasi lokal pengingat H-1 sebelum jadwal peminjaman
- [ ] Cache offline daftar ruang
- [ ] Pindah penyimpanan server dari JSON ke SQLite
- [ ] GitHub Actions menjalankan `flutter test` otomatis tiap push
- [ ] Video demo versi Tugas Besar

---

## Struktur

```
ruangpinjam/
├─ app/                        # proyek Flutter (id.ac.telkomuniversity.ruang_pinjam)
│  ├─ lib/
│  │  ├─ main.dart             # akar aplikasi, memilih halaman masuk atau utama
│  │  ├─ theme.dart, config.dart
│  │  ├─ models/               # ruang.dart, pengajuan.dart, pengguna.dart
│  │  ├─ services/             # ruang_service, auth_service, sesi_lokal, galat_api
│  │  ├─ pages/                # masuk, daftar, utama, ruang, detail, form,
│  │  │                        # pengajuan, kelola, profil, gedung
│  │  ├─ widgets/              # kartu_ruang.dart, label_status.dart
│  │  └─ utils/                # format.dart
│  ├─ test/                    # 44 test: widget, layanan, autentikasi, sesi
│  ├─ assets/                  # images/, fonts/, icon/
│  └─ pubspec.yaml
├─ server/
│  ├─ bin/server.dart          # penyalaan server, middleware, CORS
│  ├─ lib/
│  │  ├─ rute.dart             # seluruh endpoint
│  │  ├─ model.dart            # Pengguna, Pengajuan, Peran, StatusPengajuan
│  │  ├─ jadwal.dart           # aturan bentrok jadwal
│  │  ├─ penyimpanan.dart      # baca/tulis berkas JSON
│  │  ├─ sandi.dart            # hash sandi dan token sesi
│  │  └─ sesi.dart             # sesi login dan middleware
│  ├─ test/                    # 40 test: jadwal, sandi, dan seluruh endpoint
│  └─ data/ruang.json          # 14 ruang
├─ screenshots/
└─ README.md
```

## Cara menjalankan

**1. Nyalakan server** (terminal pertama):

```bash
cd server
dart pub get
dart run bin/server.dart
# RuangPinjam API berjalan di http://0.0.0.0:8080
```

**2. Jalankan aplikasi** (terminal kedua):

```bash
cd app
flutter pub get
# Emulator Android (10.0.2.2 = localhost laptop dari emulator)
flutter run --dart-define=API_URL=http://10.0.2.2:8080
# HP Android fisik (laptop dan HP di Wi-Fi yang sama)
flutter run --dart-define=API_URL=http://<IP-laptop>:8080
```

**3. Analisis dan test:**

```bash
cd server && dart pub get && dart test     # 40 test
cd ../app && flutter analyze && flutter test   # 44 test
```

**4. APK debug:**

```bash
cd app
flutter build apk --debug --dart-define=API_URL=http://10.0.2.2:8080
```

## Endpoint

Endpoint bertanda 🔒 membutuhkan header `Authorization: Bearer <token>`.

| Metode | Endpoint | Akses | Keterangan |
|---|---|---|---|
| GET | `/ruang` | umum | Daftar ruang, opsional `?jenis=`, `?cari=`, `?minKapasitas=` |
| GET | `/ruang/<id>` | umum | Satu ruang berdasarkan id |
| GET | `/ruang/<id>/jadwal?tanggal=` | umum | **Tubes:** jam yang sudah terpakai pada tanggal itu |
| GET | `/gedung` | umum | **Endpoint khas:** daftar gedung dan jumlah ruangnya |
| POST | `/auth/daftar` | umum | **Tubes:** buat akun mahasiswa baru |
| POST | `/auth/masuk` | umum | **Tubes:** login, membalas token sesi |
| GET | `/auth/saya` | 🔒 | **Tubes:** identitas pengguna yang sedang login |
| POST | `/auth/keluar` | 🔒 | **Tubes:** hapus token sesi |
| GET | `/pengajuan` | 🔒 | Mahasiswa melihat miliknya, pengelola melihat semua |
| POST | `/pengajuan` | 🔒 | Ajukan peminjaman, dibalas `409` kalau jadwalnya bentrok |
| PATCH | `/pengajuan/<id>/status` | 🔒 pengelola | **Tubes:** setujui atau tolak dengan catatan |
| POST | `/pengajuan/<id>/batal` | 🔒 pemilik | **Tubes:** batalkan pengajuan sendiri |
| GET | `/statistik` | 🔒 pengelola | **Tubes:** ringkasan jumlah ruang, pengguna, dan pengajuan |

## Tangkapan layar

### Sisi mahasiswa

| Masuk | Daftar ruang | Detail ruang | Form pengajuan |
|---|---|---|---|
| ![](screenshots/05_login.png) | ![](screenshots/01_ruang.png) | ![](screenshots/02_detail.png) | ![](screenshots/03_form.png) |

| Pengajuan saya | Jadwal bentrok ditolak | Catatan dari pengelola |
|---|---|---|
| ![](screenshots/04_pengajuan.png) | ![](screenshots/06_bentrok.png) | ![](screenshots/10_catatan_mahasiswa.png) |

### Sisi pengelola

| Panel kelola | Alasan penolakan | Profil pengelola |
|---|---|---|
| ![](screenshots/07_kelola.png) | ![](screenshots/08_tolak_alasan.png) | ![](screenshots/09_profil_pengelola.png) |

---

## Pemenuhan fitur Tugas Besar

Semua path relatif terhadap akar repositori.

### Autentikasi dan peran

| Poin | File:baris | Keterangan |
|---|---|---|
| Pendaftaran akun | server/lib/rute.dart:115 | `POST /auth/daftar`, menolak NIM ganda dan sandi di bawah 6 karakter |
| Login | server/lib/rute.dart:150 | `POST /auth/masuk`, membalas `401` bila sandi salah |
| Sandi di-hash, tidak disimpan apa adanya | server/lib/sandi.dart:14 | SHA-256 bergaram, respons tidak pernah memuat `sandiHash` |
| Token sesi acak | server/lib/sandi.dart:22 | `Random.secure()`, 32 karakter heksadesimal |
| Middleware pemeriksa token | server/lib/sesi.dart:40 | Menempelkan pengguna ke `Request.context` |
| Token disimpan di ponsel | app/lib/services/sesi_lokal.dart:18 | `shared_preferences`, dipulihkan di :27 |
| Halaman login | app/lib/pages/halaman_masuk.dart:9 | Validasi kolom kosong, tampilkan/sembunyikan sandi |
| Halaman daftar akun | app/lib/pages/halaman_daftar.dart:8 | Konfirmasi ulang sandi |
| Aplikasi memilih halaman sesuai sesi | app/lib/main.dart:61 | `_perluMasuk`; ganti akun memaksa rebuild lewat `ValueKey` (:85) |
| Tampilan berbeda per peran | app/lib/pages/halaman_utama.dart:214 | Tab kedua jadi Kelola untuk pengelola, Pengajuan Saya untuk mahasiswa |

### Alur persetujuan

| Poin | File:baris | Keterangan |
|---|---|---|
| Empat status pengajuan | server/lib/model.dart:19 | Menunggu, Disetujui, Ditolak, Dibatalkan |
| Pengelola menyetujui atau menolak | server/lib/rute.dart:240 | `PATCH /pengajuan/<id>/status`, `403` untuk mahasiswa |
| Penolakan wajib beralasan | server/lib/rute.dart:240 | Ditolak tanpa catatan dibalas `400` |
| Mahasiswa membatalkan sendiri | server/lib/rute.dart:294 | Hanya pemilik, hanya status Menunggu |
| Keputusan tidak bisa diulang | server/lib/rute.dart:240 | Pengajuan yang sudah diputuskan dibalas `409` |
| Panel kelola dengan saringan status | app/lib/pages/halaman_kelola.dart:159 | `ChoiceChip` Semua/Menunggu/Disetujui/Ditolak/Dibatalkan |
| Dialog alasan penolakan | app/lib/pages/halaman_kelola.dart:36 | `showDialog` + `TextField`, alasan kosong ditolak |
| Konfirmasi sebelum membatalkan | app/lib/pages/halaman_utama.dart:93 | `AlertDialog` |
| Catatan pengelola tampil ke mahasiswa | app/lib/pages/halaman_pengajuan.dart:116 | Kotak catatan di kartu pengajuan |

### Validasi bentrok jadwal

| Poin | File:baris | Keterangan |
|---|---|---|
| Penguraian jam `HH:mm` | server/lib/jadwal.dart:8 | Menolak `25:00`, `10:75`, dan format selain `HH:mm` |
| Pemeriksaan tabrakan rentang jam | server/lib/jadwal.dart:31 | Bersentuhan di ujung tidak dihitung bentrok |
| Pemeriksaan pengajuan lengkap | server/lib/jadwal.dart:64 | Cek format, urutan jam, lalu bentrok per ruang dan tanggal |
| Status Ditolak/Dibatalkan melepas ruang | server/lib/jadwal.dart:64 | Lewat `masihMemegangRuang` |
| Jam terpakai per ruang per tanggal | server/lib/jadwal.dart:110 | Diurutkan dari paling pagi |
| Balasan `409` beserta pengajuan penghalang | server/lib/rute.dart:200 | Dibaca aplikasi lewat `GalatApi.bentrokDengan` |
| Pesan bentrok tampil di aplikasi | app/lib/pages/halaman_utama.dart:79 | SnackBar berisi pesan dari server |

### Penyimpanan dan pengujian

| Poin | File:baris | Keterangan |
|---|---|---|
| Data bertahan setelah server mati | server/lib/penyimpanan.dart:27 | `pengguna.json` dan `pengajuan.json` ditulis ulang tiap perubahan |
| Akun bawaan dibuat otomatis | server/lib/penyimpanan.dart:59 | Satu pengelola dan satu mahasiswa |
| Test aturan jadwal dan sandi | server/test/jadwal_test.dart | 17 test |
| Test seluruh endpoint | server/test/rute_test.dart | 23 test memakai folder data sementara |
| Test autentikasi dan sesi aplikasi | app/test/auth_service_test.dart | 13 test |
| Test layanan API aplikasi | app/test/ruang_service_test.dart | 17 test `MockClient` |
| Test widget | app/test/widget_test.dart | 14 widget test, termasuk login dan panel kelola |

---

## Pemenuhan fitur UTS

Semua path relatif terhadap folder `app/`, kecuali yang diawali `server/`.

### P01 & P02: Proyek dan aplikasi pertama

| Poin | File:baris | Keterangan |
|---|---|---|
| `flutter create --org id.ac.telkomuniversity` | android/app/build.gradle.kts:19 | `applicationId = "id.ac.telkomuniversity.ruang_pinjam"` |
| Nama paket bukan `com.example` | android/app/build.gradle.kts:19 | Paket `id.ac.telkomuniversity.ruang_pinjam` |
| Nama aplikasi di launcher | android/app/src/main/AndroidManifest.xml:3 | `android:label="RuangPinjam"` |
| Berjalan di emulator/HP Android, ≥ 4 screenshot | screenshots/ | Lihat bagian Tangkapan layar |
| `flutter analyze` bersih | — | Hasil: `No issues found!` |

### P03: Widget dasar, input, dan interaksi

| Poin | File:baris | Keterangan |
|---|---|---|
| StatelessWidget buatan sendiri | lib/pages/halaman_profil.dart:9 | `HalamanProfil`, juga `KartuRuang`, `LabelStatus`, `HalamanDetail` |
| StatefulWidget buatan sendiri | lib/pages/halaman_ruang.dart:9 | `HalamanRuang`, juga `HalamanUtama`, `HalamanFormPengajuan`, `HalamanMasuk`, `HalamanKelola` |
| `setState` mengubah tampilan | lib/pages/halaman_ruang.dart:120 | Ganti filter jenis ruang; juga tab di halaman_utama.dart:216 |
| TextField + TextEditingController | lib/pages/halaman_ruang.dart:28 | Kolom pencarian kode ruang |
| Controller di-`dispose` | lib/pages/halaman_ruang.dart:39 | Juga halaman_form_pengajuan.dart:35, halaman_masuk.dart:33 |
| Tombol Material 3 (≥ 2 jenis) | lib/pages/halaman_detail.dart:82 | `FilledButton`, `OutlinedButton` (:88), `IconButton` (halaman_pengajuan.dart:102), `FloatingActionButton` (halaman_utama.dart:209) |
| ChoiceChip/FilterChip/SegmentedButton | lib/pages/halaman_ruang.dart:113 | `SegmentedButton` Semua/Kelas/Lab/Aula; `ChoiceChip` di halaman_kelola.dart:159 |
| SnackBar | lib/pages/halaman_utama.dart:66 | Konfirmasi pengajuan dan pesan bentrok; juga validasi form |

### P04: Model, layout, dan navigasi bawah

| Poin | File:baris | Keterangan |
|---|---|---|
| Model ≥ 6 field, ada DateTime dan bool | lib/models/ruang.dart:2 | 7 field: id, kode, gedung, jenis, kapasitas, `adaProyektor` (bool), `tersediaMulai` (DateTime) |
| Kartu buatan sendiri dengan Row, Column, Expanded, Stack | lib/widgets/kartu_ruang.dart:18 | Row :36, Stack :39, Positioned :59, Expanded :75, Column :76 |
| ListView.builder | lib/pages/halaman_ruang.dart:151 | Daftar ruang; juga halaman_pengajuan.dart:73 |
| NavigationBar ≥ 3 tab + IndexedStack | lib/pages/halaman_utama.dart:214 | Tab Ruang, Pengajuan Saya/Kelola, Profil; IndexedStack di :178 |

### P05: Banyak halaman, async, debugging, dan test

| Poin | File:baris | Keterangan |
|---|---|---|
| Halaman detail menerima objek lewat konstruktor | lib/pages/halaman_detail.dart:8 | `HalamanDetail(ruang: ...)`, dibuka dengan `Navigator.push` di halaman_ruang.dart:67 |
| Form tambah mengembalikan data `Navigator.pop(context, data)` | lib/pages/halaman_form_pengajuan.dart:102 | Mengembalikan objek `Pengajuan` |
| Data diterima dengan `await` dan muncul di daftar | lib/pages/halaman_utama.dart:70 | Dikirim ke server di :79, lalu masuk daftar dan tab pindah |
| Cek `mounted` setelah `await` | lib/pages/halaman_utama.dart:76 | Juga halaman_ruang.dart:71, halaman_form_pengajuan.dart:49 |
| ≥ 3 widget test, `flutter test` lulus | test/widget_test.dart:41 | 14 widget test; total 44 test aplikasi + 40 test server |

### P06: Tema, font, dan ikon

| Poin | File:baris | Keterangan |
|---|---|---|
| ThemeData + `ColorScheme.fromSeed` warna khas | lib/theme.dart:10 | Seed merah Telkom `0xFFB71C1C` (:4) |
| `darkTheme` | lib/main.dart:75 | `temaGelap`, `ThemeMode.system` |
| Warna dari `Theme.of(context).colorScheme` | lib/widgets/label_status.dart:13 | Tidak ada `Colors.xxx` sama sekali di `lib/` |
| Font kustom | pubspec.yaml:38 | Plus Jakarta Sans dari `assets/fonts/`, dipakai di lib/theme.dart:9 |
| Ikon launcher sendiri (`flutter_launcher_icons`) | pubspec.yaml:21 | Sumber `assets/icon/icon.png`, ikon adaptif Android |
| Gambar aset lokal di pubspec | pubspec.yaml:35 | `logo.png` (halaman_profil.dart:54), `kosong.png` (halaman_pengajuan.dart:45) |

### P07: Web service, HTTP, dan JSON

| Poin | File:baris | Keterangan |
|---|---|---|
| `server/` shelf + shelf_router, ≥ 12 item JSON | server/lib/rute.dart:39 | 14 ruang di `server/data/ruang.json` |
| GET daftar item | server/lib/rute.dart:39 | `GET /ruang` dengan tiga penyaring |
| GET satu item berdasarkan id | server/lib/rute.dart:65 | `GET /ruang/<id>`, 404 jika tidak ada |
| GET endpoint khas tema | server/lib/rute.dart:100 | `GET /gedung`, dipakai di lib/services/ruang_service.dart:60 |
| Paket `http` | lib/services/ruang_service.dart:14 | `http.Client` disuntikkan lewat konstruktor |
| API_URL dari `--dart-define` | lib/config.dart:3 | `String.fromEnvironment('API_URL')` |
| `fromJson`/`toJson` + konversi DateTime | lib/models/ruang.dart:21 | `DateTime.parse` :29, `toIso8601String` di `toJson` :40 |
| FutureBuilder 3 keadaan | lib/pages/halaman_ruang.dart:126 | Memuat :131, gagal :186 dengan tombol Coba lagi :199, berhasil |
| Test MockClient | test/ruang_service_test.dart | 17 test layanan tanpa server sungguhan |

### Fitur khas tema (Proyek 2)

| Poin | File:baris | Keterangan |
|---|---|---|
| Model `Ruang` sesuai panduan | lib/models/ruang.dart:2 | id, kode, gedung, jenis, kapasitas, adaProyektor, tersediaMulai |
| Tab Ruang · Pengajuan Saya · Profil | lib/pages/halaman_utama.dart:214 | |
| Form pengajuan dengan `showDatePicker` | lib/pages/halaman_form_pengajuan.dart:42 | Ruang, tanggal, jam mulai–selesai, keperluan |
| `showTimePicker` | lib/pages/halaman_form_pengajuan.dart:54 | Jam mulai dan jam selesai, divalidasi |
| SegmentedButton jenis ruang | lib/pages/halaman_ruang.dart:113 | |
| Pencarian kode ruang | lib/pages/halaman_ruang.dart:86 | Tidak peka huruf besar/kecil |
| Status berwarna dari colorScheme | lib/widgets/label_status.dart:13 | Empat status, masing-masing warna dan ikon sendiri |

### Nilai tambah

| Poin | File:baris | Keterangan |
|---|---|---|
| POST form ke server (+5) | lib/services/ruang_service.dart:99 | Dipanggil di halaman_utama.dart:79; server di server/lib/rute.dart:200 |
| Pull-to-refresh (+2) | lib/pages/halaman_ruang.dart:142 | `RefreshIndicator`; juga di halaman_pengajuan.dart dan halaman_kelola.dart |
| Animasi Hero kartu → detail (+3) | lib/widgets/kartu_ruang.dart:42 | Pasangan di halaman_detail.dart:24 |
