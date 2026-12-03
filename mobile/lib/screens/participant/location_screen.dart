import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../services/device_location.dart';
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
    this.officeName = 'Kantor DKP Jatim',
    this.initials,
    this.initialFix,
    this.onFix,
    this.actionLabel,
    this.actionIcon = Icons.login_rounded,
    this.onAction,
  });

  final LatLng? office;
  final double? radiusMeters;
  final DeviceLocator locate;
  final String officeName;
  final String? initials;
  final DeviceFix? initialFix;
  final ValueChanged<DeviceFix>? onFix;

  /// Tombol presensi di panel bawah; kosong berarti disembunyikan.
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAction;

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  DeviceFix? _fix;
  bool _locating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fix = widget.initialFix;
    if (widget.office != null && widget.radiusMeters != null) _locate();
  }

  Future<void> _locate() async {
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
    if (action == null) return;
    Navigator.of(context).pop();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final office = widget.office;
    final radius = widget.radiusMeters;
    final topInset = MediaQuery.paddingOf(context).top;
    if (office == null || radius == null) {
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
                      'Titik kantor dan radius belum tersedia dari server. '
                      'Hubungi pengelola.',
                ),
              ],
            ),
          ),
        ),
      );
    }
    final fix = _fix;
    final distance = fix?.distanceTo(office);
    final inside = distance != null && distance <= radius;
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
                isUserInside: fix == null || inside,
                userInitials: widget.initials,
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
                            '${widget.officeName} · radius ${radius.round()} m',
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
              child: _panel(fix, distance, inside),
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

  Widget _panel(DeviceFix? fix, double? distance, bool inside) {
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
        : inside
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
                  distance == null ? '-' : '${distance.round()} m',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  'Akurasi',
                  fix == null ? '-' : '±${fix.accuracy.round()} m',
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
            const SizedBox(height: 14),
            PillButton(
              label: widget.actionLabel!,
              icon: widget.actionIcon,
              height: 64,
              background: AppColors.glassTint,
              shadow: false,
              onPressed: widget.onAction == null ? null : _runAction,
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
