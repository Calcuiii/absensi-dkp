import 'package:flutter/material.dart';

import '../../models/admin_attendance.dart';
import '../../widgets/desk_widgets.dart' show attendanceDate;
import 'admin_theme.dart';
import 'admin_widgets.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.view,
    required this.onRefresh,
    required this.onOpenDetail,
  });

  final RosterView view;
  final Future<void> Function() onRefresh;
  final void Function(AdminParticipantRow row, DateTime date) onOpenDetail;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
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

  void _showInfo() {
    final roster = widget.view.roster;
    final deadline = roster?.deadline;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tentang ringkasan'),
        content: Text(
          'Data diambil langsung dari presensi peserta di SI-MELAYUR dan '
          'statusnya dihitung server.\n\n'
          '${deadline == null || deadline.isEmpty ? 'Batas jam masuk belum dimuat.' : 'Saat ini, peserta yang masuk sesudah pukul ${deadline.replaceAll(':', '.')} WIB tercatat terlambat. Perubahan jadwal tidak mengubah status yang sudah tercatat.'}'
          '${roster != null && !roster.permissionsTracked ? '\n\nPencatatan izin/sakit belum tersedia di SI-MELAYUR, sehingga jumlahnya selalu 0.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final roster = view.roster;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ringkasan Monitoring'),
        actions: [
          IconButton(
            tooltip: 'Informasi ringkasan',
            onPressed: _showInfo,
            icon: const Icon(Icons.info_outline_rounded),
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
            const Text(
              'Monitoring Presensi',
              style: TextStyle(
                color: AdminColors.navy,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 15,
                  color: AdminColors.muted,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    attendanceDate(roster?.date ?? DateTime.now()),
                    style: const TextStyle(
                      color: AdminColors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (view.loading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            if (roster == null && view.error != null)
              AdminPlaceholder(
                icon: Icons.cloud_off_outlined,
                title: 'Data belum dimuat',
                message: view.error!,
                error: true,
                onRetry: widget.onRefresh,
              )
            else if (roster != null) ...[
              if (view.error != null) ...[
                Text(
                  view.error!,
                  style: const TextStyle(
                    color: AdminColors.danger,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const AdminSectionTitle('Ringkasan Hari Ini'),
              const SizedBox(height: 12),
              _Stats(summary: roster.summary),
              const SizedBox(height: 22),
              AdminSearchBar(
                controller: _search,
                filter: _filter,
                onFilter: (status) => setState(() => _filter = status),
              ),
              const SizedBox(height: 22),
              ..._participants(roster),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _participants(AdminRoster roster) {
    final rows = filterRows(roster.participants, _search.text, _filter);
    final filtering = _search.text.trim().isNotEmpty || _filter != null;
    return [
      AdminSectionTitle('Peserta Hari Ini', trailing: '${rows.length} peserta'),
      const SizedBox(height: 12),
      if (rows.isEmpty)
        AdminPlaceholder(
          icon: Icons.person_search_outlined,
          title: filtering
              ? 'Peserta tidak ditemukan'
              : 'Belum ada peserta aktif',
          message: filtering
              ? 'Coba nama atau filter lain.'
              : 'Peserta magang yang aktif hari ini akan tampil di sini.',
        )
      else
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ParticipantCard(
              row: row,
              onTap: () => widget.onOpenDetail(row, roster.date),
            ),
          ),
    ];
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.summary});

  final AdminSummary summary;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'Total Peserta',
        summary.total,
        Icons.groups_outlined,
        AdminColors.ocean,
      ),
      (
        'Sudah Masuk',
        summary.checkedIn,
        Icons.login_rounded,
        AdminColors.success,
      ),
      (
        'Belum Masuk',
        summary.notCheckedIn,
        Icons.hourglass_empty_rounded,
        AdminColors.grey,
      ),
      ('Terlambat', summary.late, Icons.schedule_outlined, AdminColors.danger),
      (
        'Izin/Sakit Tercatat',
        summary.permission,
        Icons.medical_information_outlined,
        AdminColors.ocean,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (label, value, icon, color) in items)
              SizedBox(
                width: width,
                child: AdminCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: color, size: 21),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$value',
                              style: const TextStyle(
                                color: AdminColors.navy,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AdminColors.muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ParticipantCard extends StatelessWidget {
  const _ParticipantCard({required this.row, required this.onTap});

  final AdminParticipantRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = row.status;
    final color = status == AdminStatus.late
        ? AdminColors.danger
        : status.color;
    return AdminCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              AdminAvatar(name: row.name),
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
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      'Masuk ${row.checkIn ?? '—'}   Keluar ${row.checkOut ?? '—'}',
                      style: const TextStyle(
                        color: AdminColors.navy,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AdminChip(label: status.shortLabel, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
