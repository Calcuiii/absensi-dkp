import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../theme/app_theme.dart';
import '../../widgets/attendance_map_view.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import '../../widgets/marine_widgets.dart';

/// Shows only the account and records returned by the server.
class ConnectedDashboard extends StatefulWidget {
  const ConnectedDashboard({
    super.key,
    required this.access,
    required this.records,
    required this.historyLoaded,
    required this.busy,
    required this.onRefresh,
    required this.onCheckIn,
    required this.onCheckOut,
    required this.onLogout,
    this.office,
    this.error,
    this.notice,
    this.now,
  });

  final Map<String, dynamic> access;
  final List<Map<String, dynamic>> records;
  final Map<String, dynamic>? office;
  final bool historyLoaded;
  final bool busy;
  final VoidCallback onRefresh, onCheckIn, onCheckOut, onLogout;
  final String? error, notice;
  final DateTime? now;

  @override
  State<ConnectedDashboard> createState() => _ConnectedDashboardState();
}

class _ConnectedDashboardState extends State<ConnectedDashboard> {
  int _index = 0;

  bool get _admin => widget.access['role'] == 'admin';
  DateTime get _now =>
      (widget.now ?? DateTime.now()).toUtc().add(const Duration(hours: 7));
  String get _day => DateFormat('yyyy-MM-dd').format(_now);
  String get _name =>
      '${widget.access['name'] ?? widget.access['email'] ?? (_admin ? 'Admin' : 'Peserta')}';
  Iterable<Map<String, dynamic>> get _todayRecords =>
      widget.records.where((record) => record['date'] == _day);
  Map<String, dynamic> get _today => _todayRecords.firstOrNull ?? const {};
  LatLng? get _officePosition {
    final latitude = widget.office?['latitude'];
    final longitude = widget.office?['longitude'];
    return latitude is num && longitude is num
        ? LatLng(latitude.toDouble(), longitude.toDouble())
        : null;
  }

  String? _time(dynamic sample) {
    if (sample is! Map || sample['at'] is! String) return null;
    final stamp = DateTime.tryParse(sample['at'] as String);
    if (stamp == null) return null;
    return DateFormat('HH.mm')
        .format(stamp.toUtc().add(const Duration(hours: 7)));
  }

  Widget _refreshButton() => IconButton(
    onPressed: widget.busy ? null : widget.onRefresh,
    tooltip: 'Muat ulang riwayat',
    icon: const Icon(Icons.refresh_rounded),
  );

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _admin ? 'Ringkasan hari ini' : 'Presensi hari ini',
      _admin ? 'Data presensi' : 'Riwayat presensi',
      'Profil akun',
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: RefreshIndicator(
              onRefresh: () async => widget.onRefresh(),
              child: ListView(
                key: PageStorageKey(_index),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 25, 22, 30),
                children: [
                  if (_index == 0 && !_admin && widget.historyLoaded)
                    BrandMasthead(action: _refreshButton())
                  else
                    DeskHeading(
                      title: tabs[_index],
                      detail: _index == 0 ? _name : null,
                      action: _index < 2 ? _refreshButton() : null,
                    ),
                  if (widget.busy)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: LinearProgressIndicator(
                        semanticsLabel: 'Memuat data',
                      ),
                    ),
                  if (widget.error != null)
                    _message(widget.error!, error: true),
                  if (widget.notice != null) _message(widget.notice!),
                  const SizedBox(height: 18),
                  if (_index == 0)
                    ...(_admin ? _adminHome() : _participantHome()),
                  if (_index == 1) ..._history(),
                  if (_index == 2) ..._profile(),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: BottomNav(
        currentIndex: _index,
        onTap: (value) => setState(() => _index = value),
        destinations: [
          NavigationDestination(
            icon: Icon(
              _admin ? Icons.people_outline_rounded : Icons.today_outlined,
            ),
            selectedIcon: Icon(
              _admin ? Icons.people_rounded : Icons.today_rounded,
            ),
            label: _admin ? 'Ringkasan' : 'Beranda',
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_rounded),
            label: _admin ? 'Data Presensi' : 'Riwayat',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _message(String text, {bool error = false}) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: error ? const Color(0xFFFCECEB) : const Color(0xFFE6F3EF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            text,
            style: TextStyle(
              color: error ? AppColors.danger : AppColors.success,
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _participantHome() {
    final checkIn = _time(_today['checkIn']);
    final checkOut = _time(_today['checkOut']);
    final office = _officePosition;
    final radius = widget.office?['radiusMeters'];
    return [
      if (widget.historyLoaded)
        AttendanceJournal(
          date: attendanceDate(_now),
          checkIn: checkIn,
          checkOut: checkOut,
          participantName: _name,
          action: checkOut == null
              ? ElevatedButton.icon(
                  onPressed: widget.busy || office == null || radius is! num
                      ? null
                      : checkIn == null
                      ? widget.onCheckIn
                      : widget.onCheckOut,
                  icon: Icon(
                    checkIn == null
                        ? Icons.login_rounded
                        : Icons.logout_rounded,
                  ),
                  label: Text(
                    checkIn == null ? 'Presensi Masuk' : 'Presensi Keluar',
                  ),
                )
              : null,
        )
      else
        EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Riwayat belum dimuat',
          message: 'Muat ulang data sebelum melakukan presensi.',
          onRetry: widget.busy ? null : widget.onRefresh,
        ),
      const SizedBox(height: 22),
      const SectionTitle(title: 'Lokasi kantor DKP Jatim'),
      const SizedBox(height: 8),
      if (office != null && radius is num) ...[
        AttendanceMapView(
          height: 190,
          officeName: 'Kantor DKP Jatim',
          officeLocation: office,
          radiusMeters: radius.toDouble(),
        ),
        const SizedBox(height: 8),
        const Text(
          'Lokasi diperiksa saat kamu mencatat presensi.',
          style: TextStyle(color: AppColors.muted),
        ),
      ] else if (widget.historyLoaded)
        const Text('Area presensi belum disiapkan. Hubungi pengelola.'),
    ];
  }

  List<Widget> _adminHome() => [
    Text(
      '${attendanceDate(_now)} • WIB',
      style: const TextStyle(color: AppColors.muted),
    ),
    const SizedBox(height: 10),
    if (widget.historyLoaded) ...[
      MarinePanel(
        dark: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(
            children: [
              _totalRow(
                'Presensi masuk',
                _todayRecords.where((r) => _time(r['checkIn']) != null).length,
              ),
              const Divider(color: Color(0xFF7997B8)),
              _totalRow(
                'Presensi pulang',
                _todayRecords.where((r) => _time(r['checkOut']) != null).length,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 15),
      ElevatedButton(
        onPressed: () => setState(() => _index = 1),
        child: const Text('Buka data presensi'),
      ),
    ] else
      EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Data belum dimuat',
        message: 'Muat ulang untuk melihat presensi peserta.',
        onRetry: widget.busy ? null : widget.onRefresh,
      ),
  ];

  Widget _totalRow(String label, int value) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label, style: const TextStyle(color: AppColors.paleBlue)),
    trailing: Text(
      '$value',
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(color: AppColors.white),
    ),
  );

  List<Widget> _history() => [
    Text(
      _admin
          ? 'Presensi peserta hari ini.'
          : 'Menampilkan hingga 31 hari yang memiliki catatan terbaru.',
      style: const TextStyle(color: AppColors.muted),
    ),
    const SizedBox(height: 14),
    if (!widget.historyLoaded)
      EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Riwayat belum dimuat',
        message: 'Muat ulang untuk mengambil data.',
        onRetry: widget.busy ? null : widget.onRefresh,
      )
    else if (widget.records.isEmpty)
      const EmptyState(
        icon: Icons.event_note_outlined,
        title: 'Belum ada catatan presensi',
        message: 'Catatan akan tampil setelah presensi berhasil disimpan.',
      )
    else
      InfoCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (index, record) in widget.records.indexed) ...[
              if (index > 0) const Divider(),
              _recordRow(record),
            ],
          ],
        ),
      ),
  ];

  Widget _recordRow(Map<String, dynamic> record) {
    final rawDate = '${record['date'] ?? ''}';
    final date = DateTime.tryParse(rawDate);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      title: Text(
        date == null ? 'Tanggal tidak tersedia' : attendanceDate(date),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_admin) Text('${record['name'] ?? record['uid'] ?? 'Peserta'}'),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              Text('Masuk ${_time(record['checkIn']) ?? 'belum tercatat'}'),
              Text('Pulang ${_time(record['checkOut']) ?? 'belum tercatat'}'),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _profile() => [
    InfoCard(
      child: Column(
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Nama'),
            subtitle: Text(_name),
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Email Google'),
            subtitle: Text('${widget.access['email'] ?? 'Tidak tersedia'}'),
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Peran'),
            subtitle: Text(_admin ? 'Admin/PJ' : 'Peserta'),
          ),
          if (!_admin && widget.access['institution'] != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Institusi asal'),
              subtitle: Text('${widget.access['institution']}'),
            ),
          if (!_admin &&
              widget.access['startDate'] != null &&
              widget.access['endDate'] != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Periode magang'),
              subtitle: Text(
                '${widget.access['startDate']} – ${widget.access['endDate']}',
              ),
            ),
        ],
      ),
    ),
    const SizedBox(height: 18),
    OutlinedButton.icon(
      onPressed: widget.busy ? null : _confirmLogout,
      icon: const Icon(Icons.logout_rounded),
      label: const Text('Keluar / Ganti Akun'),
    ),
  ];

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu dapat masuk kembali menggunakan akun Google.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) widget.onLogout();
  }
}
