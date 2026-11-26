import 'package:flutter/material.dart';

import '../../data/demo_data.dart' as demo;
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import 'correction_screen.dart';

class ParticipantDetailScreen extends StatelessWidget {
  const ParticipantDetailScreen({super.key, required this.participant});

  final AdminParticipant participant;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (participant.status) {
      AttendanceStatus.onTime => ('Tepat waktu', AppColors.success),
      AttendanceStatus.late => ('Terlambat', AppColors.warning),
      AttendanceStatus.permission => ('Izin/Sakit tercatat', AppColors.info),
      AttendanceStatus.empty => ('Belum masuk', AppColors.muted),
    };
    final isDemoOwner = participant.name == demo.participant.name;
    return PageShell(
      title: 'Detail peserta',
      showBack: true,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
        children: [
          DeskHeading(
            title: participant.name,
            detail: '${participant.activity} • ${participant.institution}',
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: color),
          ),
          const SizedBox(height: 14),
          AttendanceJournal(
            date: 'Senin, 26 Oktober 2026 • WIB',
            checkIn: participant.hasCheckedIn ? participant.checkIn : null,
            checkOut: participant.hasCheckedOut ? participant.checkOut : null,
            showCompletion: false,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CorrectionScreen(participant: participant),
              ),
            ),
            icon: const Icon(Icons.edit_calendar_outlined),
            label: const Text('Koreksi presensi'),
          ),
          if (isDemoOwner) ...[
            const SizedBox(height: 23),
            const SectionTitle(title: 'Informasi magang'),
            const SizedBox(height: 10),
            InfoCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Email'),
                    subtitle: Text(demo.participant.email),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Penempatan'),
                    subtitle: Text(demo.participant.placement),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pembimbing'),
                    subtitle: Text(demo.participant.supervisor),
                  ),
                ],
              ),
            ),
          ],
          if (participant.status == AttendanceStatus.permission) ...[
            const SizedBox(height: 20),
            const DemoNote(
              text: 'Izin atau sakit tercatat. Bukti lampiran tidak tersedia pada data contoh ini.',
            ),
          ],
        ],
      ),
    );
  }
}
