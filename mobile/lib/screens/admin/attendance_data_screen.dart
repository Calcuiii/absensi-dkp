import 'package:flutter/material.dart';

import '../../models/admin_attendance.dart';
import '../../widgets/desk_widgets.dart' show attendanceDate;
import 'admin_theme.dart';
import 'admin_widgets.dart';

class AttendanceDataScreen extends StatefulWidget {
  const AttendanceDataScreen({
    super.key,
    required this.view,
    required this.date,
    required this.onPickDate,
    required this.onRefresh,
    required this.onExport,
    required this.onOpenDetail,
    this.exporting = false,
    this.futureDate = false,
    this.leaveSection,
  });

  final RosterView view;
  final DateTime date;
  final VoidCallback onPickDate;
  final Future<void> Function() onRefresh;
  final VoidCallback onExport;
  final void Function(AdminParticipantRow row, DateTime date) onOpenDetail;
  final bool exporting;
  final bool futureDate;

  /// Daftar izin/sakit pada tanggal terpilih, bila sumber datanya tersedia.
  final Widget? leaveSection;

  @override
  State<AttendanceDataScreen> createState() => _AttendanceDataScreenState();
}

class _AttendanceDataScreenState extends State<AttendanceDataScreen> {
  final _search = TextEditingController();
  AdminStatus? _filter;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final roster = view.roster;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Presensi'),
        actions: [
          if (!widget.futureDate)
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              label: const Text('Unduh Excel'),
              onPressed: roster == null || widget.exporting
                  ? null
                  : widget.onExport,
              icon: widget.exporting
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_rounded),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            _DateCard(
              date: widget.date,
              label: widget.futureDate
                  ? 'Tanggal Izin / Sakit'
                  : 'Tanggal Presensi',
              onChange: widget.onPickDate,
            ),
            if (!widget.futureDate) ...[
              const SizedBox(height: 14),
              AdminSearchBar(
                controller: _search,
                filter: _filter,
                onFilter: (status) => setState(() => _filter = status),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final choice in <AdminStatus?>[
                      null,
                      AdminStatus.onTime,
                      AdminStatus.late,
                      AdminStatus.permission,
                      AdminStatus.notCheckedIn,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(choice?.label ?? 'Semua'),
                          selected: _filter == choice,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            fontFamily: 'Manrope',
                            color: _filter == choice
                                ? AdminColors.white
                                : AdminColors.navy,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) => setState(() => _filter = choice),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            if (widget.leaveSection != null) ...[
              widget.leaveSection!,
              const SizedBox(height: 20),
            ],
            if (view.loading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            if (widget.futureDate)
              const Text('Presensi belum tersedia untuk tanggal mendatang.')
            else if (roster == null && view.error != null)
              AdminPlaceholder(
                icon: Icons.cloud_off_outlined,
                title: 'Data belum dimuat',
                message: view.error!,
                error: true,
                onRetry: widget.onRefresh,
              )
            else if (roster != null)
              ..._list(roster),
          ],
        ),
      ),
    );
  }

  List<Widget> _list(AdminRoster roster) {
    final rows = filterRows(roster.participants, _search.text, _filter);
    final filtering = _search.text.trim().isNotEmpty || _filter != null;
    return [
      AdminSectionTitle('Daftar Peserta', trailing: '${rows.length} peserta'),
      const SizedBox(height: 12),
      if (rows.isEmpty)
        AdminPlaceholder(
          icon: Icons.search_off_outlined,
          title: filtering ? 'Data tidak ditemukan' : 'Belum ada peserta aktif',
          message: filtering
              ? 'Tidak ada peserta yang cocok dengan pencarian atau filter.'
              : 'Tidak ada peserta magang aktif pada tanggal ini.',
        )
      else
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _RowCard(
              row: row,
              onTap: () => widget.onOpenDetail(row, roster.date),
            ),
          ),
    ];
  }
}

class _DateCard extends StatelessWidget {
  const _DateCard({
    required this.date,
    required this.label,
    required this.onChange,
  });

  final DateTime date;
  final String label;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => AdminCard(
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AdminColors.paleBlue,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.calendar_month_outlined,
            color: AdminColors.ocean,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AdminColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                attendanceDate(date),
                style: const TextStyle(
                  color: AdminColors.navy,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: onChange,
          icon: const Icon(Icons.edit_calendar_outlined, size: 18),
          label: const Text('Ubah'),
        ),
      ],
    ),
  );
}

class _RowCard extends StatelessWidget {
  const _RowCard({required this.row, required this.onTap});

  final AdminParticipantRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = row.status;
    return AdminCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              AdminAvatar(name: row.name, radius: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AdminColors.navy,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (row.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        row.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AdminColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        _Time(
                          Icons.login_rounded,
                          'Masuk ${row.checkIn ?? '—'}',
                        ),
                        const SizedBox(width: 12),
                        _Time(
                          Icons.logout_rounded,
                          'Keluar ${row.checkOut ?? '—'}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 70,
                child: Column(
                  children: [
                    Icon(status.icon, color: status.color, size: 22),
                    const SizedBox(height: 4),
                    Text(
                      status.label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: status.color,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Time extends StatelessWidget {
  const _Time(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Flexible(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AdminColors.muted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AdminColors.navy,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
