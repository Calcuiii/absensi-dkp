import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';
import 'common_widgets.dart';
import 'marine_widgets.dart';

String attendanceDate(DateTime date) {
  const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
}

class DeskHeading extends StatelessWidget {
  const DeskHeading({super.key, required this.title, this.detail, this.action});

  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          width: 32,
          child: Divider(color: AppColors.teal, thickness: 3),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: type.headlineMedium),
              ),
            ),
            if (action != null) ...[const SizedBox(width: 8), action!],
          ],
        ),
        if (detail != null) ...[
          const SizedBox(height: 8),
          Text(
            detail!,
            style: type.bodyMedium?.copyWith(color: AppColors.muted),
          ),
        ],
      ],
    );
  }
}

class AttendanceJournal extends StatelessWidget {
  const AttendanceJournal({
    super.key,
    required this.date,
    required this.checkIn,
    required this.checkOut,
    this.action,
    this.participantName,
    this.showCompletion = true,
  });

  final String date;
  final String? checkIn;
  final String? checkOut;
  final Widget? action;
  final String? participantName;
  final bool showCompletion;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InfoCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (participantName != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(7, 7, 7, 0),
              child: AttendanceCover(
                date: date,
                name: participantName!,
                inProgress: checkIn != null,
                completed: checkOut != null,
              ),
            )
          else
            MarinePanel(
              dark: true,
              radius: 0,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.today_outlined,
                      color: AppColors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        date,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final metrics = [
                      _TimeSlot(label: 'Masuk', time: checkIn),
                      _TimeSlot(label: 'Pulang', time: checkOut),
                    ];
                    if (constraints.maxWidth < 255 ||
                        MediaQuery.textScalerOf(context).scale(14) > 19) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          metrics.first,
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 12),
                          metrics.last,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: metrics.first),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.only(left: 17),
                            decoration: const BoxDecoration(
                              border: Border(
                                left: BorderSide(color: AppColors.border),
                              ),
                            ),
                            child: metrics.last,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                if (action != null) ...[
                  const SizedBox(height: 18),
                  action!,
                ] else if (showCompletion &&
                    participantName == null &&
                    checkOut != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Presensi hari ini lengkap.',
                    style: TextStyle(
                      color: colors.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeSlot extends StatelessWidget {
  const _TimeSlot({required this.label, required this.time});

  final String label;
  final String? time;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(
            label == 'Masuk'
                ? Icons.south_east_rounded
                : Icons.north_east_rounded,
            color: AppColors.ocean,
            size: 16,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 5),
      if (time == null)
        const Text(
          'Belum tercatat',
          style: TextStyle(color: AppColors.muted, fontSize: 14),
        )
      else
        Text(
          time!,
          style: const TextStyle(
            color: AppColors.navy,
            fontSize: 27,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
    ],
  );
}

class AccountHeading extends StatelessWidget {
  const AccountHeading({
    super.key,
    required this.name,
    required this.email,
    required this.initials,
    this.status,
  });

  final String name;
  final String email;
  final String initials;
  final Widget? status;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CircleAvatar(
        radius: 24,
        backgroundColor: AppColors.paleBlue,
        foregroundColor: AppColors.navy,
        child: Text(
          initials,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 14),
      DeskHeading(title: name, detail: email),
      if (status != null) ...[const SizedBox(height: 10), status!],
    ],
  );
}

class ParticipantLedger extends StatelessWidget {
  const ParticipantLedger({
    super.key,
    required this.participants,
    required this.onOpen,
  });

  final List<AdminParticipant> participants;
  final ValueChanged<AdminParticipant> onOpen;

  @override
  Widget build(BuildContext context) => InfoCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (index, participant) in participants.indexed) ...[
          if (index > 0) const Divider(),
          _ParticipantRow(
            participant: participant,
            onOpen: () => onOpen(participant),
          ),
        ],
      ],
    ),
  );
}

class _ParticipantRow extends StatelessWidget {
  const _ParticipantRow({required this.participant, required this.onOpen});

  final AdminParticipant participant;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (participant.status) {
      AttendanceStatus.onTime => ('Tepat waktu', AppColors.success),
      AttendanceStatus.late => ('Terlambat', AppColors.warning),
      AttendanceStatus.permission => (
        'Izin atau sakit tercatat',
        AppColors.info,
      ),
      AttendanceStatus.empty => ('Belum masuk', AppColors.muted),
    };
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      onTap: onOpen,
      title: Text(
        participant.name,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${participant.activity} • ${participant.institution}'),
          const SizedBox(height: 5),
          Wrap(
            spacing: 12,
            runSpacing: 3,
            children: [
              Text(
                label,
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
              if (participant.hasCheckedIn)
                Text('Masuk ${participant.checkIn} WIB'),
            ],
          ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
