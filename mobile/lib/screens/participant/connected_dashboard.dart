import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../models/models.dart';
import '../../services/device_location.dart';
import '../../services/geofence.dart';
import '../../services/pj_contact.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import '../../widgets/glass_widgets.dart';
import '../../widgets/samudra_widgets.dart';
import 'location_screen.dart';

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
    this.lastFix,
    this.locate,
    this.watch,
  });

  final Map<String, dynamic> access;
  final List<Map<String, dynamic>> records;
  final Map<String, dynamic>? office;
  final bool historyLoaded;
  final bool busy;
  final VoidCallback onRefresh, onCheckIn, onCheckOut, onLogout;
  final String? error, notice;
  final DateTime? now;

  /// Lokasi terakhir yang dibaca saat presensi, bila ada.
  final DeviceFix? lastFix;

  /// Pembaca lokasi untuk layar Lokasi; bawaan memakai GPS perangkat.
  final DeviceLocator? locate;

  /// Aliran lokasi untuk layar Lokasi; bawaan GPS perangkat bila [locate]
  /// juga kosong.
  final DeviceFixStream? watch;

  @override
  State<ConnectedDashboard> createState() => _ConnectedDashboardState();
}

enum _HistoryFilter { all, present, open }

class _ConnectedDashboardState extends State<ConnectedDashboard> {
  static const _officeName = 'Kantor DKP Jatim';
  static const _days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  int _index = 0;
  _HistoryFilter _filter = _HistoryFilter.all;
  DeviceFix? _screenFix;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    // Jam besar di Beranda ikut berjalan; dimatikan saat waktu disuntik (tes).
    if (widget.now == null) {
      _clock = Timer.periodic(const Duration(seconds: 15), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  bool get _admin => widget.access['role'] == 'admin';
  DateTime get _now =>
      (widget.now ?? DateTime.now()).toUtc().add(const Duration(hours: 7));
  String get _day => DateFormat('yyyy-MM-dd').format(_now);
  String get _name =>
      '${widget.access['name'] ?? widget.access['email'] ?? (_admin ? 'Admin' : 'Peserta')}';
  String get _firstName {
    final base = _name.contains('@') ? _name.split('@').first : _name;
    final first = base.trim().split(RegExp(r'\s+')).first;
    return first.isEmpty ? 'Peserta' : first;
  }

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

  double? get _radius {
    final radius = widget.office?['radiusMeters'];
    return radius is num ? radius.toDouble() : null;
  }

  OfficeArea? get _area => OfficeArea.fromJson(widget.office);

  /// Bacaan lokasi terbaru antara layar Lokasi dan presensi terakhir.
  DeviceFix? get _fix {
    final a = _screenFix, b = widget.lastFix;
    if (a == null) return b;
    if (b == null) return a;
    return a.capturedAt.isAfter(b.capturedAt) ? a : b;
  }

  String _shortDate(DateTime date) =>
      '${_days[date.weekday - 1]}, ${date.day} ${monthName(date.month)}';

  VoidCallback? get _attendanceAction {
    final checkIn = attendanceTime(_today['checkIn']);
    final checkOut = attendanceTime(_today['checkOut']);
    if (checkOut != null) return null;
    if (widget.busy || !widget.historyLoaded || _area == null) {
      return null;
    }
    return checkIn == null ? widget.onCheckIn : widget.onCheckOut;
  }

  void _openLocation() {
    final office = _officePosition;
    final radius = _radius;
    final checkIn = attendanceTime(_today['checkIn']);
    final checkOut = attendanceTime(_today['checkOut']);
    final action = _attendanceAction;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LocationScreen(
          office: office,
          radiusMeters: radius,
          officeName: _officeName,
          initials: initialsOf(_name),
          initialFix: _fix,
          locate: widget.locate ?? readDeviceLocation,
          watch:
              widget.watch ??
              (widget.locate == null ? watchDeviceLocation : null),
          maxAccuracyMeters: _area?.maxAccuracyMeters,
          onFix: (fix) {
            if (mounted) setState(() => _screenFix = fix);
          },
          actionLabel: checkOut != null
              ? null
              : checkIn == null
              ? 'Presensi Masuk'
              : 'Presensi Pulang',
          actionIcon: checkIn == null
              ? Icons.login_rounded
              : Icons.logout_rounded,
          onAction: action,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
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
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 130),
                  children: [
                    ..._heading(),
                    if (widget.busy)
                      const Padding(
                        padding: EdgeInsets.only(top: 14),
                        child: LinearProgressIndicator(
                          semanticsLabel: 'Memuat data',
                          borderRadius: BorderRadius.all(Radius.circular(99)),
                        ),
                      ),
                    if (widget.error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: GlassMessage(text: widget.error!, error: true),
                      ),
                    if (widget.notice != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: GlassMessage(text: widget.notice!),
                      ),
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
        bottomNavigationBar: FloatingNavBar(
          currentIndex: _index,
          onTap: (value) => setState(() => _index = value),
          items: [
            FloatingNavItem(
              icon: Icon(
                _admin ? Icons.people_outline_rounded : Icons.home_outlined,
              ),
              selectedIcon: Icon(
                _admin ? Icons.people_rounded : Icons.home_rounded,
              ),
              label: _admin ? 'Ringkasan' : 'Beranda',
            ),
            FloatingNavItem(
              icon: const Icon(Icons.history_rounded),
              label: _admin ? 'Data Presensi' : 'Riwayat',
            ),
            const FloatingNavItem(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }

  Widget _refreshButton({double size = 44}) => RoundIconButton(
    icon: Icons.refresh_rounded,
    tooltip: 'Muat ulang riwayat',
    size: size,
    onPressed: widget.busy ? null : widget.onRefresh,
  );

  List<Widget> _heading() {
    if (_index == 0 && !_admin) {
      return [
        Row(
          children: [
            GradientAvatar(initials: initialsOf(_name)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SI-MELAYUR · DKP Jatim',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                  Text(
                    _shortDate(_now),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            RoundIconButton(
              icon: Icons.location_on_outlined,
              tooltip: 'Lihat lokasi kantor',
              onPressed: _openLocation,
            ),
            const SizedBox(width: 8),
            _refreshButton(),
          ],
        ),
        const SizedBox(height: 20),
        GlassTitle('Halo, $_firstName!\nSiap presensi?', size: 34),
      ];
    }
    final title = switch (_index) {
      0 => 'Ringkasan hari ini',
      1 => _admin ? 'Data presensi' : 'Riwayat',
      _ => 'Profil',
    };
    return [
      Row(
        children: [
          Expanded(child: GlassTitle(title)),
          if (_index < 2) _refreshButton(size: 46),
          if (_index == 2) _logoutPill(),
        ],
      ),
      if (_index == 0) ...[
        const SizedBox(height: 6),
        Text(
          '${attendanceDate(_now)} · WIB',
          style: const TextStyle(
            color: AppColors.muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ];
  }

  // ------------------------------------------------------------------
  // BERANDA
  // ------------------------------------------------------------------

  List<Widget> _participantHome() {
    if (!widget.historyLoaded) {
      return [
        const SizedBox(height: 4),
        EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Riwayat belum dimuat',
          message: 'Muat ulang data sebelum melakukan presensi.',
          onRetry: widget.busy ? null : widget.onRefresh,
        ),
      ];
    }
    final checkIn = attendanceTime(_today['checkIn']);
    final checkOut = attendanceTime(_today['checkOut']);
    return [
      _heroCard(checkIn, checkOut),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(child: _timeCard('Masuk', Icons.login_rounded, checkIn)),
          const SizedBox(width: 12),
          Expanded(child: _timeCard('Pulang', Icons.logout_rounded, checkOut)),
        ],
      ),
      const SizedBox(height: 18),
      _locationRow(),
      if (checkOut == null) ...[
        const SizedBox(height: 18),
        PillButton(
          label: checkIn == null ? 'Presensi Masuk' : 'Presensi Pulang',
          icon: checkIn == null ? Icons.login_rounded : Icons.logout_rounded,
          onPressed: _attendanceAction,
        ),
      ],
    ];
  }

  Widget _heroCard(String? checkIn, String? checkOut) {
    final (status, dot, detail, progress) = checkIn == null
        ? (
            'BELUM PRESENSI MASUK',
            AppColors.sunny,
            'WIB · catat presensi masuk saat tiba',
            0.0,
          )
        : checkOut == null
        ? (
            'SUDAH PRESENSI MASUK',
            const Color(0xFF7EE2B8),
            'WIB · jangan lupa presensi pulang',
            .5,
          )
        : (
            'PRESENSI HARI INI SELESAI',
            AppColors.white,
            'WIB · sampai jumpa besok',
            1.0,
          );
    return Semantics(
      container: true,
      label: 'Status presensi hari ini',
      child: GradientCard(
        height: 224,
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            const Positioned(
              right: 48,
              top: 46,
              child: ExcludeSemantics(child: GlowMark(size: 48)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: dot,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          status,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .4,
                            color: AppColors.onCardSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    DateFormat('HH.mm').format(_now),
                    style: const TextStyle(
                      fontSize: 58,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -2,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onCardMuted,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              bottom: 20,
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Progres presensi hari ini',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onCardSoft,
                          ),
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onCardSoft,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _HeroProgress(value: progress),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeCard(String label, IconData icon, String? time) => Semantics(
    container: true,
    label: '$label ${time ?? 'belum tercatat'}',
    excludeSemantics: true,
    child: GlassCard(
      color: const Color(0xB8FFFFFF),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: icon),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            time ?? '--.--',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -.5,
              color: time == null ? AppColors.glassFaint : AppColors.ink,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _locationRow() {
    final area = _area;
    if (area == null) {
      return const GlassCard(
        radius: AppRadius.card,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            IconBadge(
              icon: Icons.location_off_outlined,
              size: 38,
              color: AppColors.glassWarningText,
              background: AppColors.glassWarningBg,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Area presensi belum disiapkan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Hubungi pengelola sebelum presensi.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final radius = area.radiusMeters;
    final fix = _fix;
    final check = evaluateGeofence(area, fix);
    final distance = check.distance;
    final where =
        '${distance == null ? '' : formatMeters(distance)} m dari titik pusat · radius ${formatMeters(radius)} m';
    final (icon, fg, bg, title, detail) = fix == null
        ? (
            Icons.near_me_outlined,
            AppColors.accentEnd,
            AppColors.glassIconBg,
            'Lihat lokasi & area presensi',
            '$_officeName · radius ${formatMeters(radius)} m',
          )
        : check.state == GeofenceState.waitingAccuracy
        ? (
            Icons.gps_not_fixed_rounded,
            AppColors.glassWarningText,
            AppColors.glassWarningBg,
            'Menunggu GPS lebih akurat (±${fix.accuracy.ceil()} m)',
            'Perlu ±${area.maxAccuracyMeters.floor()} m · radius ${formatMeters(radius)} m',
          )
        : check.state == GeofenceState.stale
        ? (
            Icons.history_toggle_off_rounded,
            AppColors.glassWarningText,
            AppColors.glassWarningBg,
            'Lokasi sudah usang',
            'Ketuk untuk memperbarui lokasi',
          )
        : check.state == GeofenceState.mocked
        ? (
            Icons.gpp_bad_outlined,
            AppColors.logout,
            AppColors.logoutBg,
            'Lokasi palsu terdeteksi',
            where,
          )
        : check.canAttend
        ? (
            Icons.check_circle_outline_rounded,
            AppColors.glassSuccess,
            AppColors.glassSuccessBg,
            'Di dalam area kantor',
            where,
          )
        : (
            Icons.error_outline_rounded,
            AppColors.logout,
            AppColors.logoutBg,
            'Di luar area kantor',
            where,
          );
    return GlassCard(
      radius: AppRadius.card,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: _openLocation,
      semanticLabel: '$title. $detail. Buka peta lokasi.',
      child: ExcludeSemantics(
        child: Row(
          children: [
            IconBadge(icon: icon, size: 38, color: fg, background: bg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    detail,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // RINGKASAN ADMIN (tampilan saja; alur tidak berubah)
  // ------------------------------------------------------------------

  List<Widget> _adminHome() => [
    if (widget.historyLoaded) ...[
      GradientCard(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        child: Column(
          children: [
            _totalRow(
              'Presensi masuk',
              _todayRecords
                  .where((r) => attendanceTime(r['checkIn']) != null)
                  .length,
            ),
            const Divider(color: Color(0x40FFFFFF)),
            _totalRow(
              'Presensi pulang',
              _todayRecords
                  .where((r) => attendanceTime(r['checkOut']) != null)
                  .length,
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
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

  Widget _totalRow(String label, int value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.onCardMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          '$value',
          style: const TextStyle(
            color: AppColors.white,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -.5,
          ),
        ),
      ],
    ),
  );

  // ------------------------------------------------------------------
  // RIWAYAT
  // ------------------------------------------------------------------

  bool _matches(Map<String, dynamic> record) {
    final checkIn = attendanceTime(record['checkIn']);
    final checkOut = attendanceTime(record['checkOut']);
    return switch (_filter) {
      _HistoryFilter.all => true,
      _HistoryFilter.present => checkIn != null,
      _HistoryFilter.open => checkIn != null && checkOut == null,
    };
  }

  List<Widget> _history() {
    if (!widget.historyLoaded) {
      return [
        EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Riwayat belum dimuat',
          message: 'Muat ulang untuk mengambil data.',
          onRetry: widget.busy ? null : widget.onRefresh,
        ),
      ];
    }
    if (_admin) {
      return [
        const Text(
          'Presensi peserta hari ini.',
          style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 14),
        if (widget.records.isEmpty)
          const EmptyState(
            icon: Icons.event_note_outlined,
            title: 'Belum ada catatan presensi',
            message: 'Catatan akan tampil setelah presensi berhasil disimpan.',
          )
        else
          for (final record in widget.records) ...[
            _adminRecordCard(record),
            const SizedBox(height: 10),
          ],
      ];
    }
    final visible = widget.records.where(_matches).toList();
    return [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final (filter, label) in const [
              (_HistoryFilter.all, 'Semua'),
              (_HistoryFilter.present, 'Hadir'),
              (_HistoryFilter.open, 'Belum pulang'),
            ]) ...[
              FilterPill(
                label: label,
                selected: _filter == filter,
                onTap: () => setState(() => _filter = filter),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
      const SizedBox(height: 18),
      _monthRecap(),
      const SizedBox(height: 18),
      if (widget.records.isEmpty)
        const EmptyState(
          icon: Icons.event_note_outlined,
          title: 'Belum ada catatan presensi',
          message: 'Catatan akan tampil setelah presensi berhasil disimpan.',
        )
      else if (visible.isEmpty)
        const GlassCard(
          child: Text(
            'Tidak ada catatan untuk filter ini.',
            style: TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        )
      else
        for (final record in visible) ...[
          _recordCard(record),
          const SizedBox(height: 10),
        ],
      const SizedBox(height: 4),
      const Text(
        'Menampilkan hingga 31 hari yang memiliki catatan terbaru.',
        style: TextStyle(color: AppColors.muted, fontSize: 12),
      ),
    ];
  }

  Widget _monthRecap() {
    final presentDays = <String>{
      for (final record in widget.records)
        if (attendanceTime(record['checkIn']) != null) '${record['date']}',
    };
    final monthPrefix = DateFormat('yyyy-MM').format(_now);
    final monthCount = presentDays
        .where((day) => day.startsWith(monthPrefix))
        .length;
    final today = DateTime(_now.year, _now.month, _now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final week = [for (var i = 0; i < 5; i++) monday.add(Duration(days: i))];
    final weekCount = week
        .where((d) => presentDays.contains(DateFormat('yyyy-MM-dd').format(d)))
        .length;
    const labels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum'];
    return GradientCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${monthName(_now.month)} ${_now.year}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onCardMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        text: '$monthCount',
                        children: const [
                          TextSpan(
                            text: ' hari hadir',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                              color: AppColors.onCardMuted,
                            ),
                          ),
                        ],
                      ),
                      style: const TextStyle(
                        fontSize: 50,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.5,
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0x2EFFFFFF),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Minggu ini $weekCount/5',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (i, day) in week.indexed)
                _WeekDay(
                  label: labels[i],
                  date: day.day,
                  present: presentDays.contains(
                    DateFormat('yyyy-MM-dd').format(day),
                  ),
                  today: day == today,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dateBox(DateTime? date, bool today) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      gradient: today ? AppGradients.accent : null,
      color: today ? null : AppColors.glassIconBg,
    ),
    child: date == null
        ? const Icon(Icons.event_outlined, color: AppColors.cardEnd)
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                date.day.toString().padLeft(2, '0'),
                style: TextStyle(
                  fontSize: 17,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: today ? AppColors.white : AppColors.cardEnd,
                ),
              ),
              Text(
                monthShort(date.month).toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: today ? AppColors.white : AppColors.cardEnd,
                ),
              ),
            ],
          ),
  );

  Widget _recordCard(Map<String, dynamic> record) {
    final rawDate = '${record['date'] ?? ''}';
    final date = DateTime.tryParse(rawDate);
    final today = rawDate == _day;
    final checkIn = attendanceTime(record['checkIn']);
    final checkOut = attendanceTime(record['checkOut']);
    final title = date == null
        ? 'Tanggal tidak tersedia'
        : '${_days[date.weekday - 1]}${today ? ' · hari ini' : ''}';
    final pill = checkIn != null && checkOut != null
        ? const TonePill.success(label: 'Lengkap')
        : checkIn != null
        ? const TonePill.warning(label: 'Belum pulang')
        : const TonePill.neutral(label: 'Belum');
    return GlassCard(
      radius: AppRadius.card,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _dateBox(date, today),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Masuk ${checkIn ?? '--.--'} · Pulang ${checkOut ?? '--.--'}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          pill,
        ],
      ),
    );
  }

  Widget _adminRecordCard(Map<String, dynamic> record) {
    final rawDate = '${record['date'] ?? ''}';
    final date = DateTime.tryParse(rawDate);
    return GlassCard(
      radius: AppRadius.card,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _dateBox(date, rawDate == _day),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${record['name'] ?? record['uid'] ?? 'Peserta'}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                DefaultTextStyle.merge(
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 2,
                    children: [
                      Text(
                        'Masuk ${attendanceTime(record['checkIn']) ?? 'belum tercatat'}',
                      ),
                      Text(
                        'Pulang ${attendanceTime(record['checkOut']) ?? 'belum tercatat'}',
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

  // ------------------------------------------------------------------
  // PROFIL
  // ------------------------------------------------------------------

  Widget _logoutPill() => Semantics(
    button: true,
    label: 'Keluar dari akun',
    excludeSemantics: true,
    child: Container(
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xA6FFFFFF),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xE6FFFFFF)),
        boxShadow: AppGradients.iconShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.busy ? null : _confirmLogout,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.logout_rounded,
                  size: 18,
                  color: widget.busy ? AppColors.glassFaint : AppColors.logout,
                ),
                const SizedBox(width: 8),
                Text(
                  'Keluar',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: widget.busy
                        ? AppColors.glassFaint
                        : AppColors.logout,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _whiteChip(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0x33FFFFFF),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AppColors.white,
      ),
    ),
  );

  List<Widget> _profile() {
    final institution = _text(widget.access['institution']);
    final supervisor = _text(widget.access['supervisor']);
    final supervisorPhone = _text(widget.access['supervisorPhone']);
    final period = _admin ? null : _periodCard();
    return [
      GradientCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x38FFFFFF),
                    border: Border.all(
                      color: const Color(0xCCFFFFFF),
                      width: 2,
                    ),
                  ),
                  child: Text(
                    initialsOf(_name),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.3,
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.access['email'] ?? 'Email tidak tersedia'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onCardMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _whiteChip(_admin ? 'Admin/PJ' : 'Peserta'),
                if (!_admin && institution != null) _whiteChip(institution),
              ],
            ),
          ],
        ),
      ),
      if (period != null) ...[const SizedBox(height: 16), period],
      if (!_admin && supervisor != null) ...[
        const SizedBox(height: 16),
        GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.glassIconBg,
                ),
                child: const Text(
                  'PJ',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.cardEnd,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Penanggung jawab',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                    Text(
                      supervisor,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (supervisorPhone != null)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 44),
                    backgroundColor: AppColors.glassSuccessBg,
                    foregroundColor: AppColors.glassSuccessText,
                    textStyle: const TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed: () => openPjChat(
                    context,
                    supervisor: supervisor,
                    participantName: _name,
                    phone: supervisorPhone,
                  ),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: const Text('WhatsApp'),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 16),
      GlassCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            _infoRow('Peran', _admin ? 'Admin/PJ' : 'Peserta'),
            if (!_admin && institution != null) ...[
              const Divider(),
              _infoRow('Institusi asal', institution),
            ],
            if (!_admin) ...[
              const Divider(),
              _infoRow(
                'Lokasi presensi',
                _officePosition == null ? 'Belum disiapkan' : _officeName,
              ),
            ],
          ],
        ),
      ),
    ];
  }

  String? _text(Object? value) {
    if (value == null) return null;
    final text = '$value'.trim();
    return text.isEmpty ? null : text;
  }

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
        ),
      ],
    ),
  );

  Widget? _periodCard() {
    final startText = _text(widget.access['startDate']);
    final endText = _text(widget.access['endDate']);
    if (startText == null || endText == null) return null;
    final start = DateTime.tryParse(startText);
    final end = DateTime.tryParse(endText);
    String range = '$startText – $endText';
    String? badge;
    double? progress;
    if (start != null && end != null && !end.isBefore(start)) {
      final s = DateTime(start.year, start.month, start.day);
      final e = DateTime(end.year, end.month, end.day);
      final today = DateTime(_now.year, _now.month, _now.day);
      final total = e.difference(s).inDays + 1;
      final current = today.difference(s).inDays + 1;
      range = s.year == e.year
          ? '${s.day} ${monthShort(s.month)} – ${e.day} ${monthShort(e.month)} ${e.year}'
          : '${s.day} ${monthShort(s.month)} ${s.year} – ${e.day} ${monthShort(e.month)} ${e.year}';
      if (current < 1) {
        badge = 'Belum dimulai';
        progress = 0;
      } else if (current > total) {
        badge = 'Periode selesai';
        progress = 1;
      } else {
        badge = 'Hari ke-$current dari $total';
        progress = current / total;
      }
    }
    return GlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Periode magang',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
              ),
              if (badge != null)
                Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentEnd,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            range,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -.3,
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: AppColors.glassIconBg),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress.clamp(0, 1).toDouble(),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(99)),
                          gradient: LinearGradient(
                            colors: [AppColors.cardStart, AppColors.accentEnd],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'Akses presensi berakhir otomatis setelah periode selesai.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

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

/// Bar progres di kartu gradasi: jalur transparan dan kenop putih.
class _HeroProgress extends StatelessWidget {
  const _HeroProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 18,
    child: LayoutBuilder(
      builder: (context, constraints) {
        const knob = 18.0;
        final left = (constraints.maxWidth - knob) * value.clamp(0, 1);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 5,
              height: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0x38FFFFFF),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: 5,
              height: 8,
              width: left + knob / 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xB3FFFFFF),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Positioned(
              left: left,
              top: 0,
              child: Container(
                width: knob,
                height: knob,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.white,
                  boxShadow: [
                    BoxShadow(color: Color(0x40FFFFFF), spreadRadius: 5),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// Batang hari di kartu rekap Riwayat.
/// Bulatan tanggal di rekap mingguan: centang biru bila sudah presensi masuk.
class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.label,
    required this.date,
    required this.present,
    required this.today,
  });

  final String label;
  final int date;
  final bool present;
  final bool today;

  @override
  Widget build(BuildContext context) {
    final number = Text(
      '$date',
      style: TextStyle(
        fontSize: 15,
        fontWeight: present ? FontWeight.w800 : FontWeight.w700,
        color: present
            ? AppColors.accentEnd
            : today
            ? AppColors.white
            : const Color(0xB3FFFFFF),
      ),
    );
    final Widget circle;
    if (present) {
      circle = Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x40143C8C),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: number,
          ),
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accentEnd,
                border: Border.all(color: AppColors.white, width: 2),
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 11,
                color: AppColors.white,
              ),
            ),
          ),
        ],
      );
    } else if (today) {
      circle = CustomPaint(
        painter: const _DashedCircle(),
        child: SizedBox(width: 44, height: 44, child: Center(child: number)),
      );
    } else {
      circle = Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0x24FFFFFF),
        ),
        child: number,
      );
    }
    return Semantics(
      label:
          '$label $date ${present ? 'sudah presensi' : 'belum ada presensi'}',
      excludeSemantics: true,
      child: Column(
        children: [
          circle,
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: today ? FontWeight.w800 : FontWeight.w700,
              color: today ? AppColors.white : AppColors.onCardMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedCircle extends CustomPainter {
  const _DashedCircle();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xE6FFFFFF);
    final rect = Offset.zero & size;
    const dashes = 16;
    const sweep = 2 * math.pi / dashes;
    for (var k = 0; k < dashes; k++) {
      canvas.drawArc(rect.deflate(1), k * sweep, sweep * .55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCircle oldDelegate) => false;
}
