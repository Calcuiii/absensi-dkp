import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/samudra_widgets.dart';
import 'participant_detail_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  static const _overlap = 56.0;

  int _count(AttendanceStatus status) =>
      adminParticipants.where((item) => item.status == status).length;

  void _open(BuildContext context, AdminParticipant item) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ParticipantDetailScreen(participant: item),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final total = adminParticipants.length;
    final arrived = adminParticipants.where((item) => item.hasCheckedIn).length;
    final attention = [
      ...adminParticipants.where((p) => p.status == AttendanceStatus.empty),
      ...adminParticipants.where((p) => p.status == AttendanceStatus.late),
      ...adminParticipants.where(
        (p) => p.status == AttendanceStatus.permission,
      ),
    ];

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SamudraHeader(
            waves: true,
            rings: const [80],
            ringOffset: const Offset(50, 30),
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 84),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PJ · Budi Santoso',
                            style: TextStyle(
                              color: AppColors.headerMuted,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            'Senin, 26 Okt 2026',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    HeaderIconButton(
                      icon: Icons.download_rounded,
                      label: 'Rekap',
                      tooltip: 'Unduh rekap',
                      onPressed: () => ScaffoldMessenger.of(context)
                          .showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Unduh rekap belum tersedia di mode demo.',
                              ),
                            ),
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    RingProgress(
                      value: total == 0 ? 0 : arrived / total,
                      label: '$arrived/$total',
                      semanticsLabel:
                          '$arrived dari $total peserta sudah masuk',
                      size: 96,
                      stroke: 12,
                      color: AppColors.cyanLight,
                      track: AppColors.waveLine,
                      labelColor: AppColors.white,
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              '$arrived peserta sudah masuk',
                              style: const TextStyle(
                                fontSize: 28,
                                height: 1.08,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Peserta bimbingan kamu',
                            style: TextStyle(
                              color: AppColors.headerMuted,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          OverlapBody(
            overlap: _overlap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _CountCard(
                          value: _count(AttendanceStatus.empty),
                          label: 'Belum masuk',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CountCard(
                          value: _count(AttendanceStatus.late),
                          label: 'Terlambat',
                          color: AppColors.lateAccent,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CountCard(
                          value: _count(AttendanceStatus.permission),
                          label: 'Izin/sakit',
                          color: AppColors.link,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader(title: 'Perlu perhatian'),
                  const SizedBox(height: 10),
                  if (attention.isEmpty)
                    const SurfaceCard(
                      child: Text('Semua peserta sudah masuk tepat waktu.'),
                    ),
                  for (final item in attention) ...[
                    _AttentionRow(
                      participant: item,
                      onTap: () => _open(context, item),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.value,
    required this.label,
    this.color = AppColors.ink,
  });

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => FloatingCard(
    radius: 18,
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$value',
          style: TextStyle(
            color: color,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _AttentionRow extends StatelessWidget {
  const _AttentionRow({required this.participant, required this.onTap});

  final AdminParticipant participant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = toneFor(participant.status);
    final (fg, bg) = statusToneColors(tone);
    final detail = switch (participant.status) {
      AttendanceStatus.empty =>
        'Belum masuk · ${participant.activity} ${participant.institution}',
      AttendanceStatus.late =>
        'Terlambat ${lateMinutes(participant.checkIn)} menit · ${participant.checkIn}',
      AttendanceStatus.permission =>
        'Izin/sakit · ${participant.activity} ${participant.institution}',
      AttendanceStatus.onTime => 'Tepat waktu · ${participant.checkIn}',
    };
    final dot = switch (participant.status) {
      AttendanceStatus.empty => AppColors.faint,
      AttendanceStatus.late => const Color(0xFFF59E0B),
      AttendanceStatus.permission => const Color(0xFF3B82F6),
      AttendanceStatus.onTime => AppColors.success,
    };
    return SurfaceCard(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          InitialsAvatar(
            name: participant.name,
            background: bg,
            foreground: participant.status == AttendanceStatus.empty
                ? AppColors.ink
                : fg,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  participant.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  detail,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }
}
