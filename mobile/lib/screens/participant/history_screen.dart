import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';

(String, Color) _status(AttendanceStatus status) => switch (status) {
  AttendanceStatus.onTime => ('Tepat waktu', AppColors.success),
  AttendanceStatus.late => ('Terlambat', AppColors.warning),
  AttendanceStatus.permission => ('Izin/Sakit', AppColors.info),
  AttendanceStatus.empty => ('Belum tercatat', AppColors.muted),
};

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const _demoMonth = 'Oktober 2026';
  String _month = _demoMonth;
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    final records = _month == _demoMonth
        ? attendanceRecords
        : const <AttendanceRecord>[];
    return PageShell(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 25, 22, 30),
        children: [
          DeskHeading(
            title: 'Riwayat presensi',
            action: IconButton(
              onPressed: () => setState(() => _failed = !_failed),
              tooltip: _failed
                  ? 'Pulihkan data demo'
                  : 'Simulasikan gagal muat',
              icon: const Icon(Icons.science_outlined),
            ),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: _month,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Bulan'),
            items: const [
              DropdownMenuItem(value: _demoMonth, child: Text(_demoMonth)),
              DropdownMenuItem(
                value: 'September 2026',
                child: Text('September 2026'),
              ),
              DropdownMenuItem(
                value: 'Agustus 2026',
                child: Text('Agustus 2026'),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _month = value);
            },
          ),
          const SizedBox(height: 18),
          if (_failed)
            EmptyState(
              icon: Icons.cloud_off_outlined,
              title: 'Riwayat gagal dimuat',
              message: 'Muat ulang untuk melihat catatan presensi.',
              onRetry: () => setState(() => _failed = false),
            )
          else if (records.isEmpty)
            const EmptyState(
              icon: Icons.event_note_outlined,
              title: 'Belum ada catatan',
              message: 'Data contoh tersedia pada Oktober 2026.',
            )
          else ...[
            Text(
              '${records.length} catatan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 9),
            InfoCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (index, record) in records.indexed) ...[
                    if (index > 0) const Divider(),
                    _record(record),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _record(AttendanceRecord record) {
    final (label, color) = _status(record.status);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => HistoryDetail(record: record)),
      ),
      title: Text(record.date, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          if (record.hasCheckIn || record.hasCheckOut)
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (record.hasCheckIn) Text('Masuk ${record.checkIn}'),
                if (record.hasCheckOut) Text('Pulang ${record.checkOut}'),
              ],
            )
          else if (record.note.isNotEmpty)
            Text(record.note),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class HistoryDetail extends StatelessWidget {
  const HistoryDetail({super.key, required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final (label, color) = _status(record.status);
    final isPermission = record.status == AttendanceStatus.permission;
    return PageShell(
      title: 'Detail presensi',
      showBack: true,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
        children: [
          DeskHeading(title: record.date),
          const SizedBox(height: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: color),
          ),
          const SizedBox(height: 18),
          if (isPermission)
            InfoCard(
              child: Text(
                record.note.isEmpty ? 'Izin atau sakit tercatat' : record.note,
              ),
            )
          else
            AttendanceJournal(
              date: 'Waktu Indonesia Barat',
              checkIn: record.hasCheckIn ? record.checkIn : null,
              checkOut: record.hasCheckOut ? record.checkOut : null,
              showCompletion: false,
            ),
          const SizedBox(height: 18),
          const Divider(),
          if (record.hasCheckIn || record.hasCheckOut) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Lokasi'),
              subtitle: Text(participant.placement),
            ),
            const Divider(),
          ],
          if (isPermission)
            const DemoNote(
              text: 'Catatan izin atau sakit mengikuti informasi yang sudah disampaikan kepada PJ melalui WhatsApp.',
            ),
        ],
      ),
    );
  }
}
