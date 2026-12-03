import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/samudra_widgets.dart';
import 'participant_detail_screen.dart';

class AttendanceDataScreen extends StatefulWidget {
  const AttendanceDataScreen({super.key});

  @override
  State<AttendanceDataScreen> createState() => _AttendanceDataScreenState();
}

class _AttendanceDataScreenState extends State<AttendanceDataScreen> {
  static final _demoDate = DateTime(2026, 10, 26);
  static const _statuses = <AttendanceStatus?, String>{
    null: 'Semua',
    AttendanceStatus.onTime: 'Tepat',
    AttendanceStatus.late: 'Terlambat',
    AttendanceStatus.permission: 'Izin',
    AttendanceStatus.empty: 'Belum',
  };

  DateTime _date = _demoDate;
  AttendanceStatus? _status;
  String _query = '';

  Future<void> _pickDate() async {
    final chosen = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2026),
      lastDate: DateTime(2026, 12, 31),
    );
    if (mounted && chosen != null) setState(() => _date = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final hasData = DateUtils.isSameDay(_date, _demoDate);
    final dayRecords = hasData ? adminParticipants : const <AdminParticipant>[];
    final records = dayRecords.where((item) {
      final match = '${item.name} ${item.activity} ${item.institution}'
          .toLowerCase()
          .contains(_query);
      return match && (_status == null || item.status == _status);
    }).toList();
    int count(AttendanceStatus? status) => status == null
        ? dayRecords.length
        : dayRecords.where((item) => item.status == status).length;

    return Scaffold(
      body: Column(
        children: [
          SamudraHeader(
            rings: const [70],
            ringOffset: const Offset(40, 20),
            padding: const EdgeInsets.fromLTRB(16, 26, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: const Text(
                            'Data presensi',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.5,
                            ),
                          ),
                        ),
                      ),
                      HeaderIconButton(
                        icon: Icons.calendar_today_outlined,
                        label: '${_date.day} ${monthShort(_date.month)}',
                        tooltip: 'Pilih tanggal, ${attendanceDateLabel(_date)}',
                        onPressed: _pickDate,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(fontSize: 15),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.muted,
                    ),
                    hintText: 'Cari peserta atau instansi',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in _statuses.entries)
                      HeaderChip(
                        height: 36,
                        label: '${entry.value} ${count(entry.key)}',
                        selected: _status == entry.key,
                        onTap: () => setState(() => _status = entry.key),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [
                if (records.isEmpty)
                  EmptyState(
                    icon: hasData
                        ? Icons.search_off_outlined
                        : Icons.event_busy_outlined,
                    title: hasData
                        ? 'Peserta tidak ditemukan'
                        : 'Tidak ada data contoh pada tanggal ini',
                    message: hasData
                        ? 'Coba ubah pencarian atau filter status.'
                        : 'Data contoh tersedia pada 26 Oktober 2026.',
                    actionLabel: hasData ? null : 'Buka data contoh',
                    onAction: hasData
                        ? null
                        : () => setState(() => _date = _demoDate),
                  )
                else
                  for (final item in records) ...[
                    _RecordCard(
                      participant: item,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ParticipantDetailScreen(participant: item),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String attendanceDateLabel(DateTime date) =>
      '${date.day} ${monthName(date.month)} ${date.year}';
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.participant, required this.onTap});

  final AdminParticipant participant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = statusToneColors(toneFor(participant.status));
    final isPermission = participant.status == AttendanceStatus.permission;
    return SurfaceCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                      '${participant.activity} · ${participant.institution}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip.forStatus(
                participant.status,
                label: isPermission ? 'Izin/Sakit' : null,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (isPermission)
                const _Pill(text: 'Izin/sakit tercatat')
              else if (!participant.hasCheckedIn)
                const _Pill(text: 'Belum presensi masuk')
              else ...[
                _Pill(label: 'Masuk', text: participant.checkIn),
                _Pill(
                  label: 'Pulang',
                  text: participant.hasCheckedOut
                      ? participant.checkOut
                      : '--.--',
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, this.label});

  final String? label;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text.rich(
      TextSpan(
        children: [
          if (label != null) TextSpan(text: '$label '),
          TextSpan(
            text: text,
            style: TextStyle(
              fontWeight: label == null ? FontWeight.w500 : FontWeight.w800,
            ),
          ),
        ],
      ),
      style: TextStyle(
        fontSize: 13,
        color: label == null ? AppColors.muted : AppColors.ink,
      ),
    ),
  );
}
