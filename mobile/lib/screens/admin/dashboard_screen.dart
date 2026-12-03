import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import 'participant_detail_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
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
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  Iterable<AdminAttendanceEntry> get _filteredParticipants =>
      widget.participants.where(
        (participant) => participant.name.toLowerCase().contains(_searchQuery),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Ringkasan Monitoring'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang presensi',
            onPressed: widget.busy ? null : widget.onRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: widget.onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              _buildDateHeader(),
              const SizedBox(height: 16),
              if (widget.busy) const LinearProgressIndicator(),
              if (widget.loaded) _buildStats(),
              const SizedBox(height: 24),
              if (widget.loaded) ...[
                _buildSearchSection(),
                const SizedBox(height: 20),
                _buildParticipantHeader(),
                const SizedBox(height: 10),
                _buildParticipantList(),
              ],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Monitoring Presensi',
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 15,
              color: AppColors.muted,
            ),
            const SizedBox(width: 7),
            Text(
              widget.date == null
                  ? 'Presensi hari ini'
                  : attendanceDate(widget.date!),
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStats() {
    final checkedIn = widget.participants
        .where((entry) => entry.checkIn != null)
        .length;
    final checkedOut = widget.participants
        .where((entry) => entry.checkOut != null)
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ringkasan Hari Ini',
          style: TextStyle(
            color: AppColors.navy,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.65,
          children: [
            _Stat(
              label: 'Sudah Masuk',
              value: '$checkedIn',
              icon: Icons.login_outlined,
              color: AppColors.success,
            ),
            _Stat(
              label: 'Sudah Pulang',
              value: '$checkedOut',
              icon: Icons.logout_outlined,
              color: AppColors.ocean,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchSection() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Cari nama peserta',
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: _searchController.clear,
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildParticipantHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Presensi Hari Ini',
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          '${_filteredParticipants.length} peserta',
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildParticipantList() {
    final participants = _filteredParticipants;

    if (participants.isEmpty) {
      return _EmptyParticipantState(searching: _searchQuery.isNotEmpty);
    }

    return Column(
      children: participants
          .map((participant) => _buildParticipantCard(context, participant))
          .toList(),
    );
  }

  Widget _buildParticipantCard(
    BuildContext context,
    AdminAttendanceEntry participant,
  ) {
    final hasCheckedOut = participant.checkOut != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InfoCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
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
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildAvatar(participant.name),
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
                      DefaultTextStyle.merge(
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            Text('Masuk ${participant.checkIn ?? '—'}'),
                            Text('Pulang ${participant.checkOut ?? '—'}'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill(
                  text: hasCheckedOut ? 'Pulang' : 'Tercatat',
                  icon: hasCheckedOut
                      ? Icons.logout_outlined
                      : Icons.check_circle_outline,
                  color: hasCheckedOut ? AppColors.ocean : AppColors.success,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(String name) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return CircleAvatar(
      radius: 23,
      backgroundColor: AppColors.paleBlue,
      child: Text(
        initials.isEmpty ? '?' : initials,
        style: const TextStyle(
          color: AppColors.ocean,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyParticipantState extends StatelessWidget {
  const _EmptyParticipantState({required this.searching});

  final bool searching;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.paleBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.person_search_outlined,
                color: AppColors.ocean,
                size: 26,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              searching
                  ? 'Peserta tidak ditemukan'
                  : 'Belum ada presensi tercatat',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.navy,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              searching
                  ? 'Coba cari dengan nama lain.'
                  : 'Catatan masuk dan pulang akan tampil di sini.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
