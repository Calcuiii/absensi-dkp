import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/attendance_map_view.dart';
import '../../widgets/samudra_widgets.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key, this.stage = AttendanceType.checkIn});

  final AttendanceType stage;

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  late LocationCheckState _state;
  int _checkGeneration = 0;

  @override
  void initState() {
    super.initState();

    _state = LocationCheckState.checking;

    final generation = ++_checkGeneration;
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted || generation != _checkGeneration) return;

      setState(() {
        _state = LocationCheckState.valid;
      });
    });
  }

  String get _attendanceLabel {
    return widget.stage == AttendanceType.checkIn
        ? 'Presensi Masuk'
        : 'Presensi Pulang';
  }

  bool get _canConfirm {
    return _state == LocationCheckState.valid;
  }

  void _simulateLocationCheck() {
    final generation = ++_checkGeneration;
    setState(() {
      _state = LocationCheckState.checking;
    });

    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted || generation != _checkGeneration) return;

      setState(() {
        _state = LocationCheckState.valid;
      });
    });
  }

  void _confirmAttendance() {
    if (!_canConfirm) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 40,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Presensi berhasil',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$_attendanceLabel pada '
                '${DateFormat('HH.mm').format(nowWib())} WIB telah dicatat.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, height: 1.5),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    Navigator.of(context).pop(true);
                  },
                  child: const Text('Selesai'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Koordinat Kantor DKP Provinsi Jawa Timur (Jl. Ahmad Yani No. 152 B, Surabaya)
  static const _office = LatLng(-7.328587, 112.729360);
  static const _radius = 100.0;

  // Titik simulasi posisi pengguna berdasarkan state pengujian.
  LatLng get _userPos => _state == LocationCheckState.outsideArea
      ? const LatLng(-7.338000, 112.739000)
      : const LatLng(-7.328500, 112.729300);

  bool get _hasPosition =>
      _state != LocationCheckState.checking &&
      _state != LocationCheckState.permissionDenied &&
      _state != LocationCheckState.serviceDisabled;

  int get _distance =>
      const Distance().as(LengthUnit.Meter, _office, _userPos).round();

  @override
  Widget build(BuildContext context) {
    final isCheckIn = widget.stage == AttendanceType.checkIn;
    final media = MediaQuery.of(context);
    final mapHeight = (media.size.height * .5).clamp(240.0, 470.0);
    return Scaffold(
      backgroundColor: AppColors.white,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: mapHeight,
            child: _buildMap(mapHeight),
          ),
          Positioned(
            top: media.padding.top + 20,
            left: 16,
            right: 16,
            child: Row(
              children: [
                const HeaderBackButton(light: true),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x260A2647),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    'Radius ${_radius.round()} m',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: mapHeight - 28,
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildPanel(isCheckIn),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(double height) {
    final inside = _state != LocationCheckState.outsideArea;
    return AttendanceMapView(
      officeLocation: _office,
      userLocation: _hasPosition ? _userPos : null,
      radiusMeters: _radius,
      isUserInside: inside,
      officeName: 'DKP Provinsi Jawa Timur',
      height: height,
      borderRadius: 0,
      showCaption: false,
      userCaption: _hasPosition ? 'Kamu · $_distance m dari kantor' : null,
    );
  }

  Widget _buildPanel(bool isCheckIn) {
    final showMessage =
        _state != LocationCheckState.valid &&
        _state != LocationCheckState.checking;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.fieldBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CapsLabel(
                        isCheckIn ? 'Presensi masuk' : 'Presensi pulang',
                      ),
                      const SizedBox(height: 2),
                      Semantics(
                        header: true,
                        child: const Text(
                          'DKP Jawa Timur',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  DateFormat('HH.mm').format(nowWib()),
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ..._checks(),
            if (showMessage) ...[
              const SizedBox(height: 14),
              _buildLocationStatus(),
            ],
            const SizedBox(height: 20),
            _buildConfirmButton(),
            const SizedBox(height: 12),
            const Text(
              'Peta © OpenStreetMap contributors',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 16),
            _buildDemoSelector(),
          ],
        ),
      ),
    );
  }

  /// Tiga cek lokasi: di dalam area, lokasi asli, akurasi.
  List<Widget> _checks() {
    _Check area;
    _Check genuine;
    _Check accuracy;
    switch (_state) {
      case LocationCheckState.checking:
        area = genuine = accuracy = _Check.pending;
      case LocationCheckState.permissionDenied:
      case LocationCheckState.serviceDisabled:
        area = genuine = accuracy = _Check.failed;
      case LocationCheckState.outsideArea:
        area = _Check.failed;
        genuine = accuracy = _Check.passed;
      case LocationCheckState.inaccurate:
        area = genuine = _Check.passed;
        accuracy = _Check.failed;
      case LocationCheckState.mockLocation:
        area = accuracy = _Check.passed;
        genuine = _Check.failed;
      case LocationCheckState.valid:
      case LocationCheckState.noInternet:
      case LocationCheckState.alreadyRecorded:
        area = genuine = accuracy = _Check.passed;
    }
    final inaccurate = _state == LocationCheckState.inaccurate;
    final rows = [
      _CheckRow(
        state: area,
        label: area == _Check.failed
            ? 'Di luar area kantor'
            : 'Di dalam area kantor',
        value: _hasPosition ? '$_distance m' : '–',
      ),
      _CheckRow(
        state: genuine,
        label: genuine == _Check.failed
            ? 'Terindikasi lokasi palsu'
            : 'Lokasi asli, bukan palsu',
        value: 'GPS',
      ),
      _CheckRow(
        state: accuracy,
        label: inaccurate ? 'Akurasi sinyal lemah' : 'Akurasi sinyal baik',
        value: !_hasPosition
            ? '–'
            : inaccurate
            ? '± 48 m'
            : '± 8 m',
      ),
    ];
    return [
      for (final (index, row) in rows.indexed) ...[
        if (index > 0) const SizedBox(height: 10),
        row,
      ],
    ];
  }

  Widget _buildLocationStatus() {
    final data = _locationStatusData();
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: data.background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(data.icon, color: data.color, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.title,
                    style: TextStyle(
                      color: data.color,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    data.description,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmButton() {
    final enabled = _canConfirm;
    final label = enabled
        ? 'Konfirmasi $_attendanceLabel'
        : _state == LocationCheckState.checking
        ? 'Memeriksa lokasi...'
        : 'Presensi belum dapat dilakukan';
    return SizedBox(
      height: 60,
      child: ElevatedButton(
        onPressed: enabled ? _confirmAttendance : null,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.fromLTRB(22, 8, 8, 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: enabled ? AppColors.cyan : AppColors.fieldBorder,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                enabled
                    ? Icons.arrow_forward_rounded
                    : Icons.location_searching_rounded,
                color: enabled ? AppColors.onCyan : AppColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDemoSelector() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.tune_rounded, size: 18, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButton<LocationCheckState>(
              value: _state,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              items: LocationCheckState.values
                  .map(
                    (state) => DropdownMenuItem(
                      value: state,
                      child: Text(
                        _demoLabel(state),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (state) {
                if (state == null) return;
                ++_checkGeneration;
                setState(() => _state = state);
              },
            ),
          ),
          TextButton(
            onPressed: _simulateLocationCheck,
            child: const Text('Cek ulang'),
          ),
        ],
      ),
    );
  }

  _LocationStatusData _locationStatusData() {
    switch (_state) {
      case LocationCheckState.checking:
        return const _LocationStatusData(
          icon: Icons.location_searching_rounded,
          title: 'Sedang memeriksa lokasi',
          description:
              'Mohon tunggu, sistem sedang memvalidasi lokasi perangkat.',
          color: AppColors.info,
          background: AppColors.paleBlue,
        );

      case LocationCheckState.valid:
        return const _LocationStatusData(
          icon: Icons.verified_rounded,
          title: 'Lokasi memenuhi syarat',
          description: 'Perangkat terdeteksi berada di area presensi.',
          color: AppColors.success,
          background: Color(0xFFEAF8F3),
        );

      case LocationCheckState.outsideArea:
        return const _LocationStatusData(
          icon: Icons.location_off_rounded,
          title: 'Di luar area presensi',
          description:
              'Silakan berada di area DKP Jawa Timur untuk melakukan presensi.',
          color: Colors.red,
          background: Color(0xFFFFF0F0),
        );

      case LocationCheckState.inaccurate:
        return const _LocationStatusData(
          icon: Icons.gps_not_fixed_rounded,
          title: 'Akurasi lokasi belum memadai',
          description:
              'Pindah ke area terbuka lalu coba periksa lokasi kembali.',
          color: AppColors.warning,
          background: Color(0xFFFFF8E8),
        );

      case LocationCheckState.permissionDenied:
        return const _LocationStatusData(
          icon: Icons.location_disabled_rounded,
          title: 'Izin lokasi belum diberikan',
          description: 'Aktifkan izin lokasi untuk melanjutkan presensi.',
          color: AppColors.warning,
          background: Color(0xFFFFF8E8),
        );

      case LocationCheckState.serviceDisabled:
        return const _LocationStatusData(
          icon: Icons.gps_off_rounded,
          title: 'Layanan lokasi tidak aktif',
          description: 'Aktifkan layanan lokasi pada perangkat.',
          color: AppColors.warning,
          background: Color(0xFFFFF8E8),
        );

      case LocationCheckState.mockLocation:
        return const _LocationStatusData(
          icon: Icons.warning_amber_rounded,
          title: 'Indikasi lokasi simulasi',
          description: 'Presensi tidak dapat dilanjutkan karena lokasi perangkat terindikasi simulasi.',
          color: Colors.red,
          background: Color(0xFFFFF0F0),
        );

      case LocationCheckState.noInternet:
        return const _LocationStatusData(
          icon: Icons.wifi_off_rounded,
          title: 'Tidak ada koneksi internet',
          description: 'Periksa koneksi internet lalu coba kembali.',
          color: Colors.red,
          background: Color(0xFFFFF0F0),
        );

      case LocationCheckState.alreadyRecorded:
        return const _LocationStatusData(
          icon: Icons.info_outline_rounded,
          title: 'Presensi sudah tercatat',
          description: 'Presensi untuk periode ini sudah tersimpan.',
          color: AppColors.info,
          background: AppColors.paleBlue,
        );
    }
  }

  String _demoLabel(LocationCheckState state) => switch (state) {
    LocationCheckState.checking => 'Memeriksa lokasi',
    LocationCheckState.valid => 'Lokasi valid',
    LocationCheckState.outsideArea => 'Di luar area',
    LocationCheckState.inaccurate => 'Akurasi buruk',
    LocationCheckState.permissionDenied => 'Izin lokasi ditolak',
    LocationCheckState.serviceDisabled => 'Lokasi tidak aktif',
    LocationCheckState.mockLocation => 'Mock location',
    LocationCheckState.noInternet => 'Tidak ada internet',
    LocationCheckState.alreadyRecorded => 'Sudah tercatat',
  };
}

enum _Check { pending, passed, failed }

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.state,
    required this.label,
    required this.value,
  });

  final _Check state;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final (fg, bg, icon) = switch (state) {
      _Check.passed => (
        AppColors.success,
        AppColors.successBg,
        Icons.check_rounded,
      ),
      _Check.failed => (
        AppColors.danger,
        AppColors.dangerBg,
        Icons.close_rounded,
      ),
      _Check.pending => (
        AppColors.muted,
        AppColors.border,
        Icons.more_horiz_rounded,
      ),
    };
    final status = switch (state) {
      _Check.passed => 'lolos',
      _Check.failed => 'gagal',
      _Check.pending => 'sedang diperiksa',
    };
    return Semantics(
      label: '$label, $status',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, size: 16, color: fg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(color: AppColors.muted, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationStatusData {
  const _LocationStatusData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final Color background;
}
