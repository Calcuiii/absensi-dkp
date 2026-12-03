import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';

class ParticipantDetailScreen extends StatelessWidget {
  const ParticipantDetailScreen({
    super.key,
    required this.participant,
    this.date,
  });

  final AdminAttendanceEntry participant;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Presensi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            InfoCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.paleBlue,
                  foregroundColor: AppColors.ocean,
                  child: Icon(Icons.person_outline),
                ),
                title: Text(participant.name),
                subtitle: date == null ? null : Text(attendanceDate(date!)),
              ),
            ),
            const SizedBox(height: 16),
            const SectionTitle(title: 'Catatan Presensi'),
            const SizedBox(height: 8),
            InfoCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.login_outlined),
                    title: const Text('Presensi Masuk'),
                    trailing: Text(participant.checkIn ?? 'Belum tercatat'),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.logout_outlined),
                    title: const Text('Presensi Pulang'),
                    trailing: Text(participant.checkOut ?? 'Belum tercatat'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
