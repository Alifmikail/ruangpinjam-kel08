import 'package:flutter/material.dart';

import '../models/pengajuan.dart';

/// Penanda status pengajuan. Warna dan ikonnya menyesuaikan status.
class LabelStatus extends StatelessWidget {
  final StatusPengajuan status;

  const LabelStatus({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final (Color latar, Color depan, IconData ikon) = switch (status) {
      StatusPengajuan.disetujui => (
          cs.primaryContainer,
          cs.onPrimaryContainer,
          Icons.check_circle_rounded,
        ),
      StatusPengajuan.menunggu => (
          cs.tertiaryContainer,
          cs.onTertiaryContainer,
          Icons.hourglass_top_rounded,
        ),
      StatusPengajuan.ditolak => (
          cs.errorContainer,
          cs.onErrorContainer,
          Icons.cancel_rounded,
        ),
      StatusPengajuan.dibatalkan => (
          cs.surfaceContainerHighest,
          cs.onSurfaceVariant,
          Icons.block_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 14, color: depan),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              color: depan,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
