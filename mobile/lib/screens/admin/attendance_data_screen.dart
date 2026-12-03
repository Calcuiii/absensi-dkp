import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import 'participant_detail_screen.dart';

class AttendanceDataScreen extends StatefulWidget {
  const AttendanceDataScreen({
    super.key,
    required this.participants,
    this.date,
    required this.loaded,
    required this.busy,
    required this.onRefresh,
  });

  final List<AdminAttendanceEntry> participants;
  final DateTime? date;
  final bool loaded;
  final bool busy;
  final Future<void> Function() onRefresh;

  @override
  State<AttendanceDataScreen> createState() => _AttendanceDataScreenState();
}

class _AttendanceDataScreenState extends State<AttendanceDataScreen> {
  static const _statusFilters = ['Semua', 'Sudah pulang', 'Belum pulang'];
  String _status = 'Semua';
  String _searchQuery = '';

  List<AdminAttendanceEntry> get _filteredParticipants =>
      widget.participants.where((participant) {
        final matchesStatus = switch (_status) {
          'Sudah pulang' => participant.checkOut != null,
          'Belum pulang' =>
            participant.checkIn != null && participant.checkOut == null,
          _ => true,
        };
        return matchesStatus &&
            participant.name.toLowerCase().contains(_searchQuery);
      }).toList();

  @override
  Widget build(BuildContext context) {
    final participants = _filteredParticipants;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Data Presensi'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang presensi',
            onPressed: widget.busy ? null : widget.onRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            if (widget.busy) const LinearProgressIndicator(),
            if (widget.loaded) ...[
              InfoCard(
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.paleBlue,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.calendar_month_outlined,
                        color: AppColors.ocean,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tanggal Presensi',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.date == null
                                ? 'Presensi hari ini'
                                : attendanceDate(widget.date!),
                            style: const TextStyle(
                              color: AppColors.navy,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (value) => setState(() {
                        _searchQuery = value.trim().toLowerCase();
                      }),
                      textInputAction: TextInputAction.search,
                      decoration: const InputDecoration(
                        hintText: 'Cari nama peserta...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statusFilters.map((filter) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: _status == filter,
                        onSelected: (_) {
                          setState(() {
                            _status = filter;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Catatan Presensi',
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    '${participants.length} peserta',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (participants.isEmpty)
                const EmptyState(
                  icon: Icons.search_off_outlined,
                  title: 'Data tidak ditemukan',
                  message: 'Belum ada catatan yang cocok dengan pencarian atau filter.',
                )
              else
                ...participants.map(
                  (participant) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _AttendanceParticipantCard(
                      participant: participant,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ParticipantDetailScreen(
                              participant: participant,
                              date: widget.date,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _AttendanceParticipantCard extends StatelessWidget {
  final AdminAttendanceEntry participant;
  final VoidCallback onTap;

  const _AttendanceParticipantCard({
    required this.participant,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasCheckedOut = participant.checkOut != null;
    final statusColor = hasCheckedOut ? AppColors.ocean : AppColors.success;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.paleBlue,
                child: Text(
                  _getInitials(participant.name),
                  style: const TextStyle(
                    color: AppColors.ocean,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      participant.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _TimeItem(
                          icon: Icons.login_outlined,
                          label: 'Masuk ${participant.checkIn ?? '—'}',
                        ),
                        const SizedBox(width: 10),
                        _TimeItem(
                          icon: Icons.logout_outlined,
                          label: 'Pulang ${participant.checkOut ?? '—'}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                children: [
                  Icon(
                    hasCheckedOut
                        ? Icons.logout_outlined
                        : Icons.check_circle_outline,
                    color: statusColor,
                    size: 20,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasCheckedOut ? 'Pulang' : 'Tercatat',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) {
      return '?';
    }

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class _TimeItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TimeItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.muted),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
