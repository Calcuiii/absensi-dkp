import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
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
    AttendanceStatus.onTime: 'Tepat waktu',
    AttendanceStatus.late: 'Terlambat',
    AttendanceStatus.permission: 'Izin/Sakit',
    AttendanceStatus.empty: 'Belum masuk',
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
    final records = hasData
        ? adminParticipants.where((item) {
            final match = '${item.name} ${item.activity} ${item.institution}'
                .toLowerCase()
                .contains(_query);
            return match && (_status == null || item.status == _status);
          }).toList()
        : <AdminParticipant>[];
    return PageShell(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 25, 22, 30),
        children: [
          const DeskHeading(title: 'Data presensi'),
          const SizedBox(height: 17),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(attendanceDate(_date)),
          ),
          const SizedBox(height: 12),
          TextField(
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              labelText: 'Cari peserta atau instansi',
            ),
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            children: [
              for (final entry in _statuses.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: _status == entry.key,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _status = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 20),
          SectionTitle(title: '${records.length} peserta'),
          const SizedBox(height: 10),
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
            ParticipantLedger(
              participants: records,
              onOpen: (item) => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ParticipantDetailScreen(participant: item),
                ),
              ),
            ),
          const SizedBox(height: 14),
          const Text(
            'Unduh rekap belum tersedia di mode demo.',
            style: TextStyle(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
