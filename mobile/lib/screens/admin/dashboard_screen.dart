import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import 'participant_detail_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final matched = adminParticipants
        .where(
          (item) => ('${item.name} ${item.activity} ${item.institution}')
              .toLowerCase()
              .contains(_query),
        )
        .toList();
    final arrived = adminParticipants.where((item) => item.hasCheckedIn).length;
    final absent = adminParticipants
        .where((item) => item.status == AttendanceStatus.empty)
        .length;
    final late = adminParticipants
        .where((item) => item.status == AttendanceStatus.late)
        .length;
    final excused = adminParticipants
        .where((item) => item.status == AttendanceStatus.permission)
        .length;

    return PageShell(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 25, 22, 30),
        children: [
          const DeskHeading(
            title: 'Ringkasan kehadiran',
            detail: 'Senin, 26 Oktober 2026',
          ),
          const SizedBox(height: 22),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sudah presensi masuk',
                    style: type.bodyMedium?.copyWith(color: AppColors.paleBlue),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$arrived dari ${adminParticipants.length} peserta',
                    style: type.titleLarge?.copyWith(color: AppColors.white),
                  ),
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: adminParticipants.isEmpty
                        ? 0
                        : arrived / adminParticipants.length,
                    color: AppColors.cyan,
                    backgroundColor: const Color(0xFF45617E),
                    semanticsLabel:
                        '$arrived dari ${adminParticipants.length} peserta tercatat masuk',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 15,
            runSpacing: 6,
            children: [
              Text('$absent belum masuk'),
              Text(
                '$late terlambat',
                style: const TextStyle(color: AppColors.warning),
              ),
              Text(
                '$excused izin/sakit',
                style: const TextStyle(color: AppColors.info),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const SectionTitle(title: 'Peserta'),
          const SizedBox(height: 10),
          TextField(
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              labelText: 'Cari peserta atau instansi',
            ),
          ),
          const SizedBox(height: 14),
          if (matched.isEmpty)
            const EmptyState(
              icon: Icons.search_off_outlined,
              title: 'Peserta tidak ditemukan',
              message: 'Coba nama atau instansi lain.',
            )
          else
            ParticipantLedger(
              participants: matched,
              onOpen: (item) => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ParticipantDetailScreen(participant: item),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
