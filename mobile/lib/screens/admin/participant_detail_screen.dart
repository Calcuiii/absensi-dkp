import 'package:flutter/material.dart';

import '../../models/admin_attendance.dart';
import '../../services/laravel_gateway.dart' show ServiceFailure;
import '../../widgets/desk_widgets.dart' show attendanceDate;
import 'admin_theme.dart';
import 'admin_widgets.dart';
import '../../models/leave.dart';
import '../../widgets/leave_widgets.dart';
import '../../widgets/samudra_widgets.dart' show monthShort;

const _notRecorded = 'Belum tercatat';

class ParticipantDetailScreen extends StatefulWidget {
  const ParticipantDetailScreen({
    super.key,
    required this.row,
    required this.date,
    required this.source,
    this.onSessionEnded,
  });

  /// Data ringkas dari daftar, tampil selagi detail dimuat.
  final AdminParticipantRow row;
  final DateTime date;
  final AdminDataSource source;
  final ValueChanged<String>? onSessionEnded;

  @override
  State<ParticipantDetailScreen> createState() =>
      _ParticipantDetailScreenState();
}

class _ParticipantDetailScreenState extends State<ParticipantDetailScreen> {
  AdminParticipantDetail? _detail;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await widget.source.adminDetail(
        widget.row.id,
        widget.date,
      );
      if (mounted) setState(() => _detail = detail);
    } on ServiceFailure catch (failure) {
      if (failure.sessionEnded) {
        widget.onSessionEnded?.call(failure.message);
        return;
      }
      if (mounted) setState(() => _error = failure.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Detail peserta belum dapat dimuat.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final row = detail?.participant ?? widget.row;
    return Theme(
      data: adminTheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail Peserta')),
        body: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              if (_loading) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: 12),
              ],
              if (_error != null) ...[
                AdminPlaceholder(
                  icon: Icons.cloud_off_outlined,
                  title: 'Detail belum dimuat',
                  message: _error!,
                  error: true,
                  onRetry: _load,
                ),
                const SizedBox(height: 14),
              ],
              _Header(row: row, period: detail?.periodStatus),
              const SizedBox(height: 14),
              _InfoCard(row: row, detail: detail),
              const SizedBox(height: 14),
              _AttendanceCard(row: row, date: widget.date),
              const SizedBox(height: 14),
              _PermissionCard(detail: detail),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.row, required this.period});

  final AdminParticipantRow row;
  final PeriodStatus? period;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (period) {
      PeriodStatus.ongoing => ('Sedang Berlangsung', AdminColors.success),
      PeriodStatus.upcoming => ('Belum Dimulai', AdminColors.ocean),
      PeriodStatus.ended => ('Periode Berakhir', AdminColors.grey),
      PeriodStatus.completed => ('Selesai', AdminColors.grey),
      PeriodStatus.unknown || null => (null, AdminColors.grey),
    };
    return AdminCard(
      child: Row(
        children: [
          AdminAvatar(name: row.name, radius: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  style: const TextStyle(
                    color: AdminColors.navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (row.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    row.subtitle,
                    style: const TextStyle(
                      color: AdminColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
                if (label != null) ...[
                  const SizedBox(height: 10),
                  AdminChip(label: label, color: color),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.row, required this.detail});

  final AdminParticipantRow row;
  final AdminParticipantDetail? detail;

  @override
  Widget build(BuildContext context) {
    final start = row.startDate;
    final end = row.endDate;
    final period = start == null || end == null
        ? _notRecorded
        : '${_short(start)} – ${_short(end)}';
    String orMissing(String? value) =>
        value == null || value.isEmpty ? _notRecorded : value;
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminSectionTitle('Informasi Peserta'),
          _Line(Icons.mail_outline, 'Email', orMissing(row.email)),
          _Line(Icons.work_outline, 'Kegiatan', orMissing(row.activity)),
          _Line(Icons.school_outlined, 'Institusi', orMissing(row.institution)),
          _Line(Icons.date_range_outlined, 'Periode', period),
          _Line(
            Icons.place_outlined,
            'Penempatan',
            detail == null ? '…' : orMissing(detail!.placement),
          ),
          _Line(
            Icons.supervisor_account_outlined,
            'PJ/Pembimbing',
            detail == null ? '…' : orMissing(detail!.supervisor),
          ),
        ],
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.row, required this.date});

  final AdminParticipantRow row;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final location = row.checkInLocation;
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AdminSectionTitle('Informasi Presensi'),
          _Line(Icons.calendar_today_outlined, 'Tanggal', attendanceDate(date)),
          _Line(Icons.login_rounded, 'Masuk', row.checkIn ?? 'Belum tercatat'),
          _Line(
            Icons.logout_rounded,
            'Keluar',
            row.checkOut ?? 'Belum tercatat',
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_outlined,
                  size: 18,
                  color: AdminColors.muted,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Status',
                    style: TextStyle(color: AdminColors.muted, fontSize: 13),
                  ),
                ),
                AdminChip(
                  label: row.status.label,
                  color: row.status.color,
                  icon: row.status.icon,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AdminColors.paleBlue.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AdminColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: AdminColors.ocean,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Lokasi presensi masuk',
                        style: TextStyle(
                          color: AdminColors.navy,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        location == null
                            ? 'Belum ada lokasi tercatat.'
                            : _describe(location),
                        style: const TextStyle(
                          color: AdminColors.muted,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _describe(AdminLocation location) {
    final parts = [
      '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}',
      if (location.accuracy != null) 'Akurasi ±${location.accuracy!.round()} m',
      if (location.distanceMeters != null)
        '${location.distanceMeters!.round()} m dari titik kantor',
    ];
    return parts.join('\n');
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.detail});

  final AdminParticipantDetail? detail;

  @override
  Widget build(BuildContext context) {
    final permissions = LeaveRequest.listFrom(detail?.permissions);
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminSectionTitle(
            'Izin/Sakit Tercatat',
            trailing: detail == null ? null : '${permissions.length} catatan',
          ),
          const SizedBox(height: 12),
          for (final leave in permissions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  LeaveTypePill(leave.type),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      [
                        leaveRange(leave.startDate, leave.endDate, monthShort),
                        if (leave.summary.isNotEmpty) leave.summary,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AdminColors.navy,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (permissions.isEmpty)
            Text(
              detail == null
                  ? 'Memuat catatan…'
                  : detail!.permissionsTracked
                  ? 'Belum ada catatan izin/sakit.'
                  : 'Belum ada catatan. Pencatatan izin/sakit belum tersedia di SI-MELAYUR.',
              style: const TextStyle(
                color: AdminColors.muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AdminColors.muted),
        const SizedBox(width: 10),
        SizedBox(
          width: 104,
          child: Text(
            label,
            style: const TextStyle(color: AdminColors.muted, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: value == _notRecorded
                  ? AdminColors.muted
                  : AdminColors.navy,
              fontSize: 13,
              fontWeight: value == _notRecorded
                  ? FontWeight.w500
                  : FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

String _short(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
