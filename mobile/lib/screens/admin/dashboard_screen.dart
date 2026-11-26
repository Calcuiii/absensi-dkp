import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import '../../widgets/marine_widgets.dart';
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
          MarinePanel(
            dark: true,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Sudah presensi masuk',
                          style: type.bodyMedium?.copyWith(
                            color: AppColors.paleBlue,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.assignment_turned_in_outlined,
                        color: AppColors.paleBlue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$arrived dari ${adminParticipants.length} peserta',
                    style: type.headlineMedium?.copyWith(
                      color: AppColors.white,
                      fontSize: 28,
                    ),
                  ),
                  const SizedBox(height: 14),
                  LinearProgressIndicator(
                    value: adminParticipants.isEmpty
                        ? 0
                        : arrived / adminParticipants.length,
                    color: AppColors.cyan,
                    backgroundColor: const Color(0xFF45617E),
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                    semanticsLabel:
                        '$arrived dari ${adminParticipants.length} peserta tercatat masuk',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 13),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked =
                  constraints.maxWidth < 266 ||
                  MediaQuery.textScalerOf(context).scale(14) > 18;
              final width = stacked
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 16) / 3;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: width,
                    child: _StatusCount(
                      value: absent,
                      label: 'Belum masuk',
                      color: AppColors.muted,
                      background: AppColors.white,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _StatusCount(
                      value: late,
                      label: 'Terlambat',
                      color: AppColors.warning,
                      background: const Color(0xFFFFF4E7),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _StatusCount(
                      value: excused,
                      label: 'Izin/sakit',
                      color: AppColors.info,
                      background: const Color(0xFFE8F2FF),
                    ),
                  ),
                ],
              );
            },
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

class _StatusCount extends StatelessWidget {
  const _StatusCount({
    required this.value,
    required this.label,
    required this.color,
    required this.background,
  });

  final int value;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: color),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}
