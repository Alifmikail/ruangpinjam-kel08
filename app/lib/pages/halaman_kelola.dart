import 'package:flutter/material.dart';

import '../models/pengajuan.dart';
import '../utils/format.dart';
import '../widgets/label_status.dart';

/// Tab Kelola: hanya tampil untuk pengelola.
/// Menampilkan semua pengajuan dan tombol setujui atau tolak.
class HalamanKelola extends StatefulWidget {
  final List<Pengajuan> daftar;
  final Future<void> Function() onMuatUlang;
  final Future<void> Function(Pengajuan) onSetujui;
  final Future<void> Function(Pengajuan, String catatan) onTolak;
  final bool memuat;

  const HalamanKelola({
    super.key,
    required this.daftar,
    required this.onMuatUlang,
    required this.onSetujui,
    required this.onTolak,
    this.memuat = false,
  });

  @override
  State<HalamanKelola> createState() => _HalamanKelolaState();
}

class _HalamanKelolaState extends State<HalamanKelola> {
  StatusPengajuan? _saring = StatusPengajuan.menunggu;

  /// Dimiliki State, bukan dibuat di dalam dialog, supaya tidak terpakai
  /// lagi setelah dibuang saat dialog menutup.
  final TextEditingController _alasan = TextEditingController();

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  List<Pengajuan> get _terlihat => _saring == null
      ? widget.daftar
      : widget.daftar.where((p) => p.status == _saring).toList();

  Future<void> _tanyaAlasan(Pengajuan p) async {
    _alasan.clear();
    final alasan = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tolak pengajuan'),
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${p.kodeRuang} · ${formatTanggal(p.tanggal)}'),
              const SizedBox(height: 12),
              TextField(
                key: const Key('input-alasan'),
                controller: _alasan,
                autofocus: true,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alasan penolakan',
                  hintText: 'mis. Ruang dipakai agenda fakultas',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, _alasan.text.trim()),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );

    if (!mounted || alasan == null) return;

    if (alasan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alasan penolakan wajib diisi')),
      );
      return;
    }
    await widget.onTolak(p, alasan);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final teks = Theme.of(context).textTheme;

    final jumlahMenunggu =
        widget.daftar.where((p) => p.status.menunggu).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Icon(Icons.inbox_rounded, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Text(
                jumlahMenunggu == 0
                    ? 'Tidak ada pengajuan yang menunggu'
                    : '$jumlahMenunggu pengajuan menunggu keputusan',
                style: teks.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _cip('Semua', null),
              ...StatusPengajuan.values.map((s) => _cip(s.label, s)),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: widget.memuat && widget.daftar.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: widget.onMuatUlang,
                  child: _terlihat.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(
                              height:
                                  MediaQuery.of(context).size.height * 0.5,
                              child: Center(
                                child: Text(
                                  'Tidak ada pengajuan di kategori ini',
                                  style:
                                      TextStyle(color: cs.onSurfaceVariant),
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: _terlihat.length,
                          itemBuilder: (context, i) =>
                              _kartu(_terlihat[i], cs, teks),
                        ),
                ),
        ),
      ],
    );
  }

  Widget _cip(String label, StatusPengajuan? nilai) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _saring == nilai,
        onSelected: (_) => setState(() => _saring = nilai),
      ),
    );
  }

  Widget _kartu(Pengajuan p, ColorScheme cs, TextTheme teks) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    p.kodeRuang,
                    style:
                        teks.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                LabelStatus(status: p.status),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.person_outline_rounded,
                    size: 15, color: cs.onSurfaceVariant),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    p.namaPemohon.isEmpty ? 'Tanpa nama' : p.namaPemohon,
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.schedule_rounded,
                    size: 15, color: cs.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(
                  '${formatTanggal(p.tanggal)} · ${p.jamMulai}–${p.jamSelesai}',
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(p.keperluan),
            if (p.catatan.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Catatan: ${p.catatan}',
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
              ),
            ],
            if (p.status.menunggu) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _tanyaAlasan(p),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Tolak'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.error,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => widget.onSetujui(p),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Setujui'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
