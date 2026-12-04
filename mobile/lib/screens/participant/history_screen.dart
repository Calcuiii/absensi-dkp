import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import '../../widgets/samudra_widgets.dart';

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
  // Data contoh tersedia pada Oktober 2026.
  static const _months = [(10, 'Oktober'), (9, 'September'), (8, 'Agustus')];
  int _month = 10;
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    final records = _month == 10
        ? attendanceRecords
        : const <AttendanceRecord>[];
    int count(AttendanceStatus status) =>
        records.where((r) => r.status == status).length;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          SamudraHeader(
            rings: const [70],
            ringOffset: const Offset(40, 20),
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: const Text(
                          'Riwayat presensi',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5,
                          ),
                        ),
                      ),
                    ),
                    // Alat uji tampilan gagal muat; hanya untuk build debug.
                    if (kDebugMode)
                      HeaderIconButton(
                        icon: Icons.science_outlined,
                        tooltip: _failed
                            ? 'Pulihkan data demo'
                            : 'Simulasikan gagal muat',
                        onPressed: () => setState(() => _failed = !_failed),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (month, label) in _months) ...[
                        HeaderChip(
                          label: label,
                          selected: _month == month,
                          onTap: () => setState(() => _month = month),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: HeaderStat(
                        value: '${count(AttendanceStatus.onTime)}',
                        label: 'Tepat waktu',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: HeaderStat(
                        value: '${count(AttendanceStatus.late)}',
                        label: 'Terlambat',
                        valueColor: const Color(0xFFFCD34D),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: HeaderStat(
                        value: '${count(AttendanceStatus.permission)}',
                        label: 'Izin/sakit',
                        valueColor: AppColors.cyanLight,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                  CapsLabel('${records.length} catatan ${monthName(_month)}'),
                  const SizedBox(height: 10),
                  for (final record in records) ...[
                    _DayCard(
                      record: record,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => HistoryDetail(record: record),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu satu hari: blok tanggal, jam masuk → pulang, chip status.
class _DayCard extends StatelessWidget {
  const _DayCard({required this.record, required this.onTap});

  final AttendanceRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = parseIndonesianDate(record.date);
    final isPermission = record.status == AttendanceStatus.permission;
    final title = isPermission
        ? (record.note.isEmpty ? 'Izin atau sakit' : record.note)
        : record.hasCheckIn
        ? '${record.checkIn} → ${record.hasCheckOut ? record.checkOut : '--.--'}'
        : 'Belum tercatat';
    final late = lateMinutes(record.checkIn);
    final detail = isPermission
        ? 'Tercatat untuk PJ'
        : record.status == AttendanceStatus.late && late > 0
        ? 'Terlambat $late menit'
        : durationLabel(record.checkIn, record.checkOut);
    return Semantics(
      button: true,
      label: '${record.date}, ${_status(record.status).$1}',
      child: SurfaceCard(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 48,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.paleBlue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      date == null ? '–' : '${date.day}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      date == null ? '' : weekdayShort(date),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (detail.isNotEmpty)
                    Text(
                      detail,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 13,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusChip.forStatus(record.status),
          ],
        ),
      ),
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
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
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
