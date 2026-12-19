import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../models/leave.dart';
import '../../models/models.dart';
import '../../services/attendance_schedule.dart';
import '../../services/daily_tasks.dart';
import '../../services/device_location.dart';
import '../../services/geofence.dart';
import '../../services/pj_contact.dart';
import '../../services/reminder_notifications.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import '../../widgets/glass_widgets.dart';
import '../../widgets/samudra_widgets.dart';
import '../../widgets/today_tasks_ring.dart';
import '../../widgets/leave_widgets.dart';
import 'leave_form_screen.dart';
import 'location_screen.dart';
import 'notification_screens.dart';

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
    this.schedule,
    this.error,
    this.notice,
    this.now,
    this.lastFix,
    this.locate,
    this.watch,
    this.taskStore,
    this.leaves = const [],
    this.onSubmitLeave,
    this.reminders,
  });

  final Map<String, dynamic> access;
  final List<Map<String, dynamic>> records;
  final Map<String, dynamic>? office;
  final AttendanceSchedule? schedule;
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

  /// Penyimpanan tugas harian; bawaan shared_preferences di HP.
  final TaskStore? taskStore;

  /// Izin/sakit milik peserta dari server, terbaru lebih dulu.
  final List<LeaveRequest> leaves;

  /// Kirim izin/sakit; null menyembunyikan tombol Izin / Sakit.
  final Future<LeaveRequest> Function(LeaveDraft draft)? onSubmitLeave;

  /// Pengingat presensi lokal; null menyembunyikan lonceng dan pengaturannya.
  final ReminderController? reminders;

  @override
  State<ConnectedDashboard> createState() => _ConnectedDashboardState();
}

enum _HistoryFilter { all, present, late, permit, sick }

class _ConnectedDashboardState extends State<ConnectedDashboard>
    with WidgetsBindingObserver {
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
  bool _wasPaused = false;

  /// Lembar ajakan pengingat sudah dipertimbangkan untuk sesi ini.
  bool _invited = false;

  ReminderController? get _reminders =>
      _admin || widget.reminders?.available != true ? null : widget.reminders;

  @override
  void initState() {
    super.initState();
    widget.reminders?.addListener(_remindersChanged);
    widget.reminders?.opened.addListener(_openedFromNotification);
    widget.reminders?.banner.addListener(_bannerChanged);
    WidgetsBinding.instance.addObserver(this);
    if (!_admin) widget.reminders?.setForeground(true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeInvite());
    // Jam besar di Beranda ikut berjalan; dimatikan saat waktu disuntik (tes).
    if (widget.now == null) {
      var minute = _now.minute;
      _clock = Timer.periodic(const Duration(seconds: 1), (timer) {
        final current = _now.minute;
        // Ganti tombol saat menit berganti, tetap perbarui umur GPS tiap 15 detik.
        if (current == minute && timer.tick % 15 != 0) return;
        minute = current;
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didUpdateWidget(ConnectedDashboard old) {
    super.didUpdateWidget(old);
    if (old.reminders != widget.reminders) {
      old.reminders?.removeListener(_remindersChanged);
      old.reminders?.opened.removeListener(_openedFromNotification);
      old.reminders?.banner.removeListener(_bannerChanged);
      old.reminders?.setForeground(false);
      widget.reminders?.addListener(_remindersChanged);
      widget.reminders?.opened.addListener(_openedFromNotification);
      widget.reminders?.banner.addListener(_bannerChanged);
      if (!_admin) widget.reminders?.setForeground(true);
    }
    if (!old.historyLoaded && widget.historyLoaded) _maybeInvite();
  }

  @override
  void dispose() {
    widget.reminders?.removeListener(_remindersChanged);
    widget.reminders?.opened.removeListener(_openedFromNotification);
    widget.reminders?.banner.removeListener(_bannerChanged);
    widget.reminders?.setForeground(false);
    WidgetsBinding.instance.removeObserver(this);
    _banner?.remove();
    _banner = null;
    _clock?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_admin) return;
    widget.reminders?.setForeground(state == AppLifecycleState.resumed);
    if (state == AppLifecycleState.paused) _wasPaused = true;
    if (state == AppLifecycleState.resumed) {
      final refresh = _wasPaused && !widget.busy;
      _wasPaused = false;
      setState(() {});
      // Admin dapat mengubah jadwal saat aplikasi berada di latar belakang.
      if (refresh) widget.onRefresh();
    }
  }

  OverlayEntry? _banner;

  /// Tampilkan atau tutup kartu pengingat di atas semua layar aplikasi.
  void _bannerChanged() {
    _banner?.remove();
    _banner = null;
    final reminders = widget.reminders;
    final reminder = reminders?.banner.value;
    if (!mounted || reminders == null || reminder == null) return;
    final entry = OverlayEntry(
      builder: (_) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ReminderBanner(
            reminder: reminder,
            onDismiss: reminders.dismissBanner,
            onAction: () {
              reminders.dismissBanner();
              _openedFromNotification();
            },
          ),
        ),
      ),
    );
    _banner = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  void _remindersChanged() {
    if (!mounted) return;
    setState(() {});
    _maybeInvite();
  }

  /// Notifikasi diketuk saat aplikasi berjalan: kembali ke Beranda.
  void _openedFromNotification() {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _index = 0);
  }

  /// Sekali setelah login pertama, saat riwayat sudah dimuat.
  Future<void> _maybeInvite() async {
    final reminders = _reminders;
    if (_invited || reminders == null || !widget.historyLoaded) return;
    if (reminders.settings.asked) return;
    _invited = true;
    if (reminders.permitted) {
      // Izin sudah ada (mis. Android 12 ke bawah): cukup catat.
      await reminders.answerInvite(enable: false);
      return;
    }
    if (!mounted) return;
    await showReminderInvite(context, reminders);
  }

  void _openInbox(ReminderController reminders) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NotificationInboxScreen(controller: reminders),
    ),
  );

  void _openNotificationSettings(ReminderController reminders) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => NotificationSettingsScreen(controller: reminders),
        ),
      );

  bool get _admin => widget.access['role'] == 'admin';
  // Pada versi API sebelumnya, batas tepat waktu hanya ada di data kantor.
  AttendanceSchedule get _schedule =>
      widget.schedule ??
      AttendanceSchedule.fromResponse({'office': widget.office});
  DateTime get _now => _schedule.nowWib(widget.now);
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
    final day = _day;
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
          timeBlockReason: () {
            if (!mounted) return 'Sesi berakhir. Silakan masuk kembali.';
            if (day != _day) return 'Tanggal berganti. Kembali ke Beranda.';
            return _schedule.blockedReason(_now, checkingOut: checkIn != null);
          },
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
            if (_reminders case final reminders?) ...[
              NotificationBellButton(
                key: const ValueKey('notif-bell'),
                controller: reminders,
                onPressed: () => _openInbox(reminders),
              ),
              const SizedBox(width: 8),
            ],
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
          if (_index == 1 && !_admin && widget.onSubmitLeave != null) ...[
            GradientPillButton(
              key: const ValueKey('open-leave-form'),
              label: 'Izin / Sakit',
              icon: Icons.add_rounded,
              height: 44,
              fontSize: 13,
              onPressed: widget.busy ? null : _openLeaveForm,
            ),
            const SizedBox(width: 8),
          ],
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
    final late = _isLate(_today);
    final blocked = _schedule.blockedReason(_now, checkingOut: checkIn != null);
    return [
      _heroCard(checkIn, checkOut, blocked),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: _timeCard('Masuk', Icons.login_rounded, checkIn, late: late),
          ),
          const SizedBox(width: 12),
          Expanded(child: _timeCard('Pulang', Icons.logout_rounded, checkOut)),
        ],
      ),
      const SizedBox(height: 16),
      _locationRow(),
      if (checkOut == null) ...[
        const SizedBox(height: 16),
        PillButton(
          label: checkIn == null ? 'Presensi Masuk' : 'Presensi Pulang',
          icon: checkIn == null ? Icons.login_rounded : Icons.logout_rounded,
          key: ValueKey(checkIn == null ? 'checkIn' : 'checkOut'),
          onPressed: blocked == null ? _attendanceAction : null,
        ),
      ],
      const SizedBox(height: 26),
      TodayTasksRing(
        store: widget.taskStore ?? const SharedPreferencesTaskStore(),
        account: '${widget.access['email'] ?? _name}',
        day: _day,
        checkIn: checkIn,
        checkOut: checkOut,
        late: late,
      ),
    ];
  }

  Widget _heroCard(String? checkIn, String? checkOut, String? blocked) {
    final schedule = _schedule;
    final deadline = schedule.checkInDeadline;
    final late = isLateCheckIn(DateFormat('HH.mm').format(_now), deadline);
    final checkInHint = late
        ? 'Masuk sekarang tercatat terlambat. Batas masuk ${schedule.lastCheckIn} WIB.'
        : 'Tepat waktu ${schedule.checkInOpens}–$deadline WIB';
    final (status, dot, detail) = switch ((checkIn, checkOut)) {
      (null, _) => (
        'BELUM PRESENSI MASUK',
        AppColors.sunny,
        blocked ?? checkInHint,
      ),
      (_, null) => (
        'SUDAH PRESENSI MASUK',
        const Color(0xFF7EE2B8),
        blocked ??
            'Presensi pulang ${schedule.checkOutOpens}–${schedule.checkOutCloses} WIB',
      ),
      _ => (
        'PRESENSI HARI INI SELESAI',
        AppColors.white,
        'WIB · sampai jumpa besok',
      ),
    };
    return Semantics(
      container: true,
      label: 'Status presensi hari ini',
      child: GradientCard(
        padding: EdgeInsets.zero,
        child: Stack(
          children: [
            const Positioned(
              right: 44,
              top: 40,
              child: ExcludeSemantics(child: GlowMark(size: 48)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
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
                      const SizedBox(height: 10),
                      Text(
                        DateFormat('HH.mm').format(_now),
                        style: const TextStyle(
                          fontSize: 54,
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
                const SizedBox(height: 22),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeCard(
    String label,
    IconData icon,
    String? time, {
    bool late = false,
  }) => Semantics(
    container: true,
    label: '$label ${time ?? 'belum tercatat'}${late ? ', terlambat' : ''}',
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
              if (late) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDE7E2),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: const Color(0xFFF3B7AA)),
                      ),
                      child: const Text(
                        'Terlambat',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFC2452F),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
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

  bool _isLate(Map<String, dynamic> record) => isLateCheckIn(
    attendanceTime(record['checkIn']),
    _schedule.deadlineFor(record),
  );

  bool _matches(Map<String, dynamic> record) {
    final checkIn = attendanceTime(record['checkIn']);
    return switch (_filter) {
      _HistoryFilter.all => true,
      _HistoryFilter.present => checkIn != null,
      _HistoryFilter.late => checkIn != null && _isLate(record),
      _HistoryFilter.permit || _HistoryFilter.sick => false,
    };
  }

  bool _leaveMatches(LeaveRequest leave) => switch (_filter) {
    _HistoryFilter.all => true,
    _HistoryFilter.permit => leave.type == LeaveType.permit,
    _HistoryFilter.sick => leave.type == LeaveType.sick,
    _ => false,
  };

  Future<void> _openLeaveForm() async {
    final submit = widget.onSubmitLeave;
    if (submit == null) return;
    final exit = await Navigator.of(context).push<LeaveExit>(
      MaterialPageRoute(
        builder: (_) => LeaveFormScreen(
          today: DateTime(_now.year, _now.month, _now.day),
          firstName: _firstName,
          onSubmit: submit,
        ),
      ),
    );
    if (!mounted || exit == null) return;
    setState(() {
      _index = exit == LeaveExit.home ? 0 : 1;
      _filter = _HistoryFilter.all;
    });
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
    // Presensi dan izin/sakit dalam satu daftar, tanggal terbaru dulu.
    final entries = <(String, Widget)>[
      for (final record in widget.records.where(_matches))
        ('${record['date'] ?? ''}', _recordCard(record)),
      for (final leave in widget.leaves.where(_leaveMatches))
        (leaveApiDate(leave.startDate), _leaveCard(leave)),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    final empty = widget.records.isEmpty && widget.leaves.isEmpty;
    return [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final (filter, label) in const [
              (_HistoryFilter.all, 'Semua'),
              (_HistoryFilter.present, 'Hadir'),
              (_HistoryFilter.late, 'Terlambat'),
              (_HistoryFilter.permit, 'Izin'),
              (_HistoryFilter.sick, 'Sakit'),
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
      if (empty)
        const EmptyState(
          icon: Icons.event_note_outlined,
          title: 'Belum ada catatan presensi',
          message: 'Catatan akan tampil setelah presensi berhasil disimpan.',
        )
      else if (entries.isEmpty)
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
        for (final (_, card) in entries) ...[card, const SizedBox(height: 10)],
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
    final lateDays = <String>{
      for (final record in widget.records)
        if (attendanceTime(record['checkIn']) != null && _isLate(record))
          '${record['date']}',
    };
    LeaveType? leaveOn(DateTime day) =>
        widget.leaves.where((leave) => leave.covers(day)).firstOrNull?.type;
    // Hari izin/sakit bulan ini (hari yang tetap presensi tidak dihitung).
    final monthLeave = {for (final type in LeaveType.values) type: <String>{}};
    for (final leave in widget.leaves) {
      for (
        var day = leave.startDate;
        !day.isAfter(leave.endDate);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        final key = DateFormat('yyyy-MM-dd').format(day);
        if (key.startsWith(monthPrefix) && !presentDays.contains(key)) {
          monthLeave[leave.type]!.add(key);
        }
      }
    }
    final leaveLine = [
      for (final type in LeaveType.values)
        if (monthLeave[type]!.isNotEmpty)
          '${monthLeave[type]!.length} hari ${type.label.toLowerCase()}',
    ].join(' · ');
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
                    if (leaveLine.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        leaveLine,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onCardMuted,
                        ),
                      ),
                    ],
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
                  late: lateDays.contains(DateFormat('yyyy-MM-dd').format(day)),
                  leave: leaveOn(day),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const _Legend(),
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
    // Hari dengan presensi masuk saja tetap dihitung hadir.
    final pill = checkIn == null
        ? const TonePill.neutral(label: 'Belum')
        : _isLate(record)
        ? const TonePill(
            label: 'Terlambat',
            foreground: LeaveColors.lateText,
            background: LeaveColors.lateBg,
          )
        : const TonePill.success(label: 'Hadir');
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

  Widget _leaveCard(LeaveRequest leave) {
    final today = leaveApiDate(leave.startDate) == _day;
    final title = leave.days == 1
        ? '${_days[leave.startDate.weekday - 1]}${today ? ' · hari ini' : ''}'
        : '${leave.days} hari · ${leaveRange(leave.startDate, leave.endDate, monthShort)}';
    final status = [
      'Terkirim',
      if (leave.hasAttachment) '1 lampiran',
      if (leave.seen) 'dilihat admin',
    ].join(' · ');
    return GlassCard(
      key: ValueKey('leave-${leave.id}'),
      radius: AppRadius.card,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          _dateBox(leave.startDate, today),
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
                if (leave.summary.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    leave.summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  status,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: LeaveColors.text(leave.type),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LeaveTypePill(leave.type),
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
      if (_reminders case final reminders?) ...[
        const SizedBox(height: 16),
        GlassCard(
          key: const ValueKey('open-notification-settings'),
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          onTap: () => _openNotificationSettings(reminders),
          semanticLabel: 'Pengaturan notifikasi',
          child: Row(
            children: [
              const IconBadge(icon: Icons.notifications_none_rounded, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pengaturan notifikasi',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      !reminders.permitted
                          ? 'Notifikasi HP belum diizinkan'
                          : reminders.settings.anyOn
                          ? 'Pengingat presensi aktif'
                          : 'Semua pengingat dimatikan',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.glassChevron,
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
/// Batang hari di kartu rekap Riwayat.
/// Bulatan tanggal di rekap mingguan: centang biru bila sudah presensi masuk.
class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.label,
    required this.date,
    required this.present,
    required this.today,
    this.late = false,
    this.leave,
  });

  final String label;
  final int date;
  final bool present;
  final bool today;
  final bool late;
  final LeaveType? leave;

  @override
  Widget build(BuildContext context) {
    final leave = this.leave;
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
                color: late ? LeaveColors.lateDot : AppColors.accentEnd,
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
    } else if (leave != null) {
      circle = Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: LeaveColors.dot(leave),
          border: today ? Border.all(color: AppColors.white, width: 2) : null,
        ),
        child: Text(
          '$date',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: LeaveColors.text(leave),
          ),
        ),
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
          '$label $date ${present
              ? (late ? 'terlambat' : 'sudah presensi')
              : leave != null
              ? leave.label.toLowerCase()
              : 'belum ada presensi'}',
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

/// Legenda warna di kartu rekap Riwayat.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final (color, label) in const [
          (AppColors.white, 'Hadir'),
          (LeaveColors.lateDot, 'Terlambat'),
          (LeaveColors.permitDot, 'Izin'),
          (LeaveColors.sickDot, 'Sakit'),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
                child: const SizedBox.square(dimension: 9),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onCardSoft,
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
