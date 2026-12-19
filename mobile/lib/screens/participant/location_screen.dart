import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../services/device_location.dart';
import '../../services/geofence.dart';
import '../../theme/app_theme.dart';
import '../../widgets/attendance_map_view.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/glass_widgets.dart';

/// Peta area presensi: lingkaran radius kantor, posisi perangkat, dan
/// panel kaca berisi status di dalam/luar area, jarak, akurasi, dan
/// keaslian lokasi. Nilai yang belum tersedia ditampilkan sebagai "-".
class LocationScreen extends StatefulWidget {
  const LocationScreen({
    super.key,
    required this.office,
    required this.radiusMeters,
    required this.locate,
    this.watch,
    this.maxAccuracyMeters,
    this.officeName = 'Kantor DKP Jatim',
    this.initials,
    this.initialFix,
    this.onFix,
    this.actionLabel,
    this.actionIcon = Icons.login_rounded,
    this.onAction,
    this.timeBlockReason,
    this.now = DateTime.now,
  });

  final LatLng? office;
  final double? radiusMeters;
  final DeviceLocator locate;

  /// Bila ada, posisi diperbarui terus selama layar terbuka.
  final DeviceFixStream? watch;

  /// Batas akurasi GPS dari server.
  final double? maxAccuracyMeters;
  final String officeName;
  final String? initials;
  final DeviceFix? initialFix;
  final ValueChanged<DeviceFix>? onFix;

  /// Tombol presensi di panel bawah; kosong berarti disembunyikan.
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAction;

  /// Baca ulang selama peta terbuka agar tombol mengikuti pergantian jam.
  final String? Function()? timeBlockReason;

  /// Jam untuk menilai umur bacaan; bisa diganti di tes.
  final DateTime Function() now;

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen>
    with WidgetsBindingObserver {
  DeviceFix? _fix;
  bool _locating = false;
  String? _error;
  StreamSubscription<DeviceFix>? _watching;

  /// Membangun ulang tiap detik agar bacaan yang melewati [maxFixAge]
  /// langsung menonaktifkan tombol walau GPS tidak mengirim bacaan baru.
  Timer? _ageCheck;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fix = widget.initialFix;
    _ageCheck = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && (_fix != null || widget.timeBlockReason != null)) {
        setState(() {});
      }
    });
    if (_area != null) _locate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ageCheck?.cancel();
    _watching?.cancel();
    super.dispose();
  }

  /// GPS tidak didengarkan saat aplikasi di latar belakang; bacaan lama
  /// dibuang dan pemantauan dimulai lagi saat aplikasi kembali.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final watch = widget.watch;
    if (watch == null || _area == null) return;
    if (state == AppLifecycleState.paused) {
      _watching?.cancel();
      _watching = null;
      setState(() {
        _fix = null;
        _locating = false;
      });
    } else if (state == AppLifecycleState.resumed && _watching == null) {
      _watch(watch);
    }
  }

  OfficeArea? get _area {
    final office = widget.office;
    final radius = widget.radiusMeters;
    final accuracy = widget.maxAccuracyMeters;
    return office == null || radius == null || accuracy == null
        ? null
        : OfficeArea(
            center: office,
            radiusMeters: radius,
            maxAccuracyMeters: accuracy,
          );
  }

  void _accept(DeviceFix fix) {
    if (!mounted) return;
    setState(() {
      _fix = fix;
      _error = null;
    });
    widget.onFix?.call(fix);
  }

  void _watch(DeviceFixStream watch) {
    _watching?.cancel();
    setState(() {
      _locating = true;
      _error = null;
    });
    _watching = watch().listen(
      (fix) {
        _accept(fix);
        if (mounted) setState(() => _locating = false);
      },
      // Izin dicabut, layanan lokasi mati, atau aliran berhenti: bacaan lama
      // tidak lagi dipercaya sehingga tombol presensi ikut nonaktif.
      onError: (Object error) {
        if (mounted) {
          setState(() {
            _fix = null;
            _error = locationErrorMessage(error);
            _locating = false;
          });
        }
      },
      onDone: () {
        _watching = null;
        if (mounted) {
          setState(() {
            _fix = null;
            _error ??= 'Pembaruan lokasi berhenti. Ketuk perbarui lokasi.';
            _locating = false;
          });
        }
      },
    );
  }

  Future<void> _locate() async {
    final watch = widget.watch;
    if (watch != null) return _watch(watch);
    if (_locating) return;
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final fix = await widget.locate();
      if (!mounted) return;
      setState(() => _fix = fix);
      widget.onFix?.call(fix);
    } catch (error) {
      if (mounted) setState(() => _error = locationErrorMessage(error));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _runAction() {
    final action = widget.onAction;
    if (action == null || widget.timeBlockReason?.call() != null) return;
    Navigator.of(context).pop();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final area = _area;
    final topInset = MediaQuery.paddingOf(context).top;
    if (area == null) {
      return GlassBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
              children: [
                Row(
                  children: [
                    _backButton(),
                    const SizedBox(width: 12),
                    const Expanded(child: GlassTitle('Lokasi', size: 28)),
                  ],
                ),
                const SizedBox(height: 20),
                const EmptyState(
                  icon: Icons.location_off_outlined,
                  title: 'Area presensi belum disiapkan',
                  message:
                      'Titik kantor, radius, atau batas akurasi belum '
                      'tersedia dari server. '
                      'Hubungi pengelola.',
                ),
              ],
            ),
          ),
        ),
      );
    }
    final office = area.center;
    final radius = area.radiusMeters;
    final fix = _fix;
    final check = evaluateGeofence(area, fix, now: widget.now());
    final distance = check.distance;
    return Scaffold(
      backgroundColor: AppColors.glassMid,
      body: LayoutBuilder(
        builder: (context, constraints) => Stack(
          children: [
            Positioned.fill(
              child: AttendanceMapView(
                height: constraints.maxHeight,
                borderRadius: 0,
                showCaption: false,
                officeName: widget.officeName,
                officeLocation: office,
                radiusMeters: radius,
                userLocation: fix?.point,
                isUserInside: check.state != GeofenceState.outside,
                // Tanpa inisial: penanda kecil agar lingkaran 2 m tetap terlihat.
                showRoute: true,
                fitPadding: EdgeInsets.fromLTRB(
                  40,
                  topInset + 110,
                  40,
                  widget.actionLabel == null ? 300 : 380,
                ),
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              top: topInset + 14,
              child: Row(
                children: [
                  _backButton(),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xD9FFFFFF),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.white),
                          boxShadow: AppGradients.iconShadow,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${widget.officeName} · radius ${formatMeters(radius)} m',
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  RoundIconButton(
                    icon: Icons.near_me_outlined,
                    tooltip: 'Perbarui lokasi',
                    size: 46,
                    background: const Color(0xD9FFFFFF),
                    onPressed: _locating ? null : _locate,
                  ),
                ],
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 26 + MediaQuery.paddingOf(context).bottom,
              child: _panel(fix, distance, check),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backButton() => RoundIconButton(
    icon: Icons.chevron_left_rounded,
    tooltip: 'Kembali ke beranda',
    size: 46,
    iconSize: 24,
    background: const Color(0xD9FFFFFF),
    onPressed: () => Navigator.of(context).maybePop(),
  );

  Widget _panel(DeviceFix? fix, double? distance, GeofenceCheck check) {
    final maxAccuracy = widget.maxAccuracyMeters!;
    final blocked = widget.timeBlockReason?.call();
    final (icon, fg, bg, title, detail) = _locating && fix == null
        ? (
            Icons.my_location_rounded,
            AppColors.accentEnd,
            AppColors.glassIconBg,
            'Mencari lokasimu…',
            'Pastikan GPS aktif dan berada di area terbuka.',
          )
        : fix == null
        ? (
            Icons.location_searching_rounded,
            AppColors.glassWarningText,
            AppColors.glassWarningBg,
            'Lokasi belum terbaca',
            _error ?? 'Ketuk tombol perbarui lokasi di kanan atas.',
          )
        : check.state == GeofenceState.stale
        ? (
            Icons.history_toggle_off_rounded,
            AppColors.glassWarningText,
            AppColors.glassWarningBg,
            'Lokasi sudah usang',
            'Bacaan GPS lebih dari 60 detik. Ketuk perbarui lokasi.',
          )
        : check.state == GeofenceState.mocked
        ? (
            Icons.gpp_bad_outlined,
            AppColors.logout,
            AppColors.logoutBg,
            'Lokasi palsu terdeteksi',
            'Matikan aplikasi lokasi palsu lalu coba lagi.',
          )
        : check.state == GeofenceState.waitingAccuracy
        ? (
            Icons.gps_not_fixed_rounded,
            AppColors.glassWarningText,
            AppColors.glassWarningBg,
            'Menunggu GPS lebih akurat (±${fix.accuracy.ceil()} m)',
            'Perlu ±${maxAccuracy.floor()} m atau lebih baik. '
                'Tetap di area terbuka, posisi terus diperbarui.',
          )
        : check.canAttend
        ? (
            Icons.check_rounded,
            AppColors.glassSuccess,
            AppColors.glassSuccessBg,
            'Kamu di dalam area',
            'Server tetap memeriksa ulang saat presensi.',
          )
        : (
            Icons.close_rounded,
            AppColors.logout,
            AppColors.logoutBg,
            'Kamu di luar area',
            'Mendekatlah ke kantor sebelum presensi.',
          );
    final mocked = fix?.isMocked;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: BoxDecoration(
        color: const Color(0xE0FFFFFF),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: AppColors.white),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29284682),
            blurRadius: 30,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFD3DCE9),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 14),
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                IconBadge(icon: icon, size: 44, color: fg, background: bg),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.4,
                        ),
                      ),
                      Text(
                        detail,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_locating && fix != null)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _metric(
                  'Jarak',
                  distance == null ? '-' : '${formatMeters(distance)} m',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  'Akurasi',
                  fix == null ? '-' : '±${fix.accuracy.ceil()} m',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  'Lokasi',
                  mocked == null
                      ? '-'
                      : mocked
                      ? 'Palsu'
                      : 'Asli',
                  color: mocked == null
                      ? null
                      : mocked
                      ? AppColors.logout
                      : AppColors.glassSuccess,
                ),
              ),
            ],
          ),
          if (widget.actionLabel != null) ...[
            if (blocked != null) ...[
              const SizedBox(height: 12),
              Text(
                blocked,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
            const SizedBox(height: 14),
            PillButton(
              label: widget.actionLabel!,
              icon: widget.actionIcon,
              height: 64,
              background: AppColors.glassTint,
              shadow: false,
              onPressed:
                  blocked != null || widget.onAction == null || !check.canAttend
                  ? null
                  : _runAction,
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            '© OpenStreetMap contributors',
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, {Color? color}) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.glassTint,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: color ?? AppColors.ink,
          ),
        ),
      ],
    ),
  );
}
