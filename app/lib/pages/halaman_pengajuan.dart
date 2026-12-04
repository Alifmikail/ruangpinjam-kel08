import 'package:flutter/material.dart';

import '../models/pengajuan.dart';
import '../utils/format.dart';
import '../widgets/label_status.dart';

/// Tab Pengajuan Saya: daftar pengajuan milik mahasiswa yang sedang login.
class HalamanPengajuan extends StatelessWidget {
  final List<Pengajuan> daftar;
  final ValueChanged<Pengajuan> onBatal;
  final Future<void> Function() onMuatUlang;
  final bool memuat;

  const HalamanPengajuan({
    super.key,
    required this.daftar,
    required this.onBatal,
    required this.onMuatUlang,
    this.memuat = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;

    if (memuat && daftar.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (daftar.isEmpty) {
      return RefreshIndicator(
        onRefresh: onMuatUlang,
        child: ListView(
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/images/kosong.png',
                        width: 220,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.inbox_rounded,
                          size: 120,
                          color: cs.outlineVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('Belum ada pengajuan', style: teks.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        'Tekan tombol Ajukan untuk meminjam ruang.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onMuatUlang,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: daftar.length,
        itemBuilder: (context, i) {
          final p = daftar[i];
          return Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                p.kodeRuang,
                                style: teks.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 8),
                            LabelStatus(status: p.status),
                          ],
                        ),
                      ),
                      if (p.status.menunggu)
                        IconButton(
                          tooltip: 'Batalkan pengajuan',
                          icon: Icon(Icons.close_rounded, color: cs.error),
                          onPressed: () => onBatal(p),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatTanggal(p.tanggal)} · ${p.jamMulai}–${p.jamSelesai}',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 2),
                  Text(p.keperluan),
                  if (p.catatan.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.sticky_note_2_outlined,
                              size: 16, color: cs.onSurfaceVariant),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              p.catatan,
                              style: TextStyle(
                                color: cs.onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
