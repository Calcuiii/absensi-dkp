import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../models/admin_office.dart';
import '../../services/device_location.dart';
import '../../services/laravel_gateway.dart' show ServiceFailure;
import '../../widgets/attendance_map_view.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';
import 'office_area_edit_screen.dart';

/// Titik awal peta bila belum ada area sama sekali (sekitar kantor DKP Jatim).
const fallbackOfficePoint = LatLng(-7.328587, 112.729360);

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// "7 Desember 2026 pukul 09.15 WIB" (WIB = UTC+7, tanpa bergantung zona
/// waktu perangkat).
String formatActivatedAt(DateTime at) {
  final wib = at.toUtc().add(const Duration(hours: 7));
  String two(int value) => value.toString().padLeft(2, '0');
  return '${wib.day} ${_months[wib.month - 1]} ${wib.year} '
      'pukul ${two(wib.hour)}.${two(wib.minute)} WIB';
}

/// Subjudul baris di Profil: "Kantor Pusat · radius 2 m".
String officeSummary(AdminOffice office) {
  final radius = office.radius;
  return radius == null
      ? 'Area presensi belum disiapkan'
      : 'Kantor Pusat · radius $radius m';
}

/// Label kecil bagian (huruf kecil abu).
class OfficeLabel extends StatelessWidget {
  const OfficeLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: AdminColors.muted,
      fontSize: 12,
      fontWeight: FontWeight.w600,
    ),
  );
}

/// Baris ikon + label + nilai, gaya sama dengan baris info Profil.
class OfficeInfoRow extends StatelessWidget {
  const OfficeInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? detail;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AdminColors.paleBlue,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: AdminColors.ocean),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OfficeLabel(label),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(
                color: AdminColors.navy,
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 2),
              Text(
                detail!,
                style: const TextStyle(color: AdminColors.muted, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

/// Tombol utama biru setinggi 52 di bar bawah layar area.
class OfficePrimaryButton extends StatelessWidget {
  const OfficePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    width: double.infinity,
    child: FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AdminColors.ocean,
        foregroundColor: AdminColors.white,
        disabledBackgroundColor: AdminColors.ocean.withValues(alpha: .35),
        disabledForegroundColor: AdminColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'Manrope',
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      child: busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AdminColors.white,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 19),
                  const SizedBox(width: 8),
                ],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ],
            ),
    ),
  );
}

/// Bar bawah tetap yang ikut naik di atas papan ketik.
class OfficeBottomBar extends StatelessWidget {
  const OfficeBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: AdminColors.white,
        border: Border(top: BorderSide(color: AdminColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: child,
        ),
      ),
    ),
  );
}

/// Layar Area Presensi: area yang berlaku untuk peserta saat ini.
class OfficeAreaScreen extends StatefulWidget {
  const OfficeAreaScreen({
    super.key,
    required this.source,
    this.initial,
    this.locate = readDeviceLocation,
    this.onSessionEnded,
    this.onChanged,
  });

  final AdminOfficeSource source;

  /// Data yang sudah dimuat Profil; tetap dimuat ulang dari server.
  final AdminOffice? initial;
  final DeviceLocator locate;
  final ValueChanged<String>? onSessionEnded;

  /// Area baru berhasil diaktifkan.
  final ValueChanged<AdminOffice>? onChanged;

  @override
  State<OfficeAreaScreen> createState() => _OfficeAreaScreenState();
}

class _OfficeAreaScreenState extends State<OfficeAreaScreen> {
  late AdminOffice? _office = widget.initial;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final office = await widget.source.adminOffice();
      if (mounted) setState(() => _office = office);
    } catch (error) {
      if (!mounted) return;
      if (error is ServiceFailure && error.sessionEnded) {
        widget.onSessionEnded?.call(error.message);
        return;
      }
      setState(
        () => _error = error is ServiceFailure
            ? error.message
            : 'Area presensi belum dapat dimuat. Coba kembali.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final office = _office;
    if (office == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final updated = await Navigator.of(context).push<AdminOffice>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => OfficeAreaEditScreen(
          office: office,
          source: widget.source,
          locate: widget.locate,
          onSessionEnded: widget.onSessionEnded,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() => _office = updated);
    widget.onChanged?.call(updated);
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Area baru aktif. Presensi berikutnya memakai titik ini.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: adminTheme,
    child: Builder(builder: _build),
  );

  Widget _build(BuildContext context) {
    final office = _office;
    return Scaffold(
      appBar: AppBar(title: const Text('Area Presensi')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            if (office == null && _loading)
              const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (office == null)
              AdminPlaceholder(
                icon: Icons.wifi_off_rounded,
                title: 'Area belum dapat dimuat',
                message: _error ?? 'Coba kembali.',
                error: true,
                onRetry: _load,
              )
            else ...[
              if (_error != null) ...[
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AdminColors.danger,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              _AreaCard(office: office),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  _footnote(office),
                  style: const TextStyle(
                    color: AdminColors.muted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: office == null
          ? null
          : OfficeBottomBar(
              child: OfficePrimaryButton(
                label: office.area == null
                    ? 'Atur Area Presensi'
                    : 'Ubah Area Presensi',
                icon: Icons.edit_location_alt_outlined,
                onPressed: _loading ? null : _edit,
              ),
            ),
    );
  }

  String _footnote(AdminOffice office) {
    const rule =
        'Peserta hanya bisa presensi masuk dan pulang di dalam lingkaran ini.';
    final at = office.activatedAt;
    if (office.source == OfficeSource.database && at != null) {
      final by = office.activatedBy;
      return 'Diaktifkan ${formatActivatedAt(at)}'
          '${by == null ? '' : ' oleh $by'}. $rule';
    }
    if (office.source == OfficeSource.env) {
      return 'Area ini masih dari pengaturan awal server. $rule';
    }
    return 'Belum ada area presensi. Peserta belum bisa presensi sampai '
        'area diaktifkan.';
  }
}

class _AreaCard extends StatelessWidget {
  const _AreaCard({required this.office});

  final AdminOffice office;

  @override
  Widget build(BuildContext context) {
    final area = office.area;
    final address = office.address;
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OfficeLabel('Area yang berlaku untuk peserta'),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  office.name,
                  style: const TextStyle(
                    color: AdminColors.navy,
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              area == null
                  ? const AdminChip(label: 'Belum ada', color: AdminColors.grey)
                  : const AdminChip(
                      label: 'Aktif',
                      color: AdminColors.success,
                      icon: Icons.check_circle_rounded,
                    ),
            ],
          ),
          if (area != null) ...[
            const SizedBox(height: 14),
            AttendanceMapView(
              officeLocation: area.center,
              radiusMeters: area.radiusMeters,
              officeName: office.name,
              height: 200,
              borderRadius: 16,
              showCaption: false,
              fitPadding: const EdgeInsets.all(40),
            ),
            const SizedBox(height: 16),
            OfficeInfoRow(
              icon: Icons.apartment_rounded,
              label: 'Alamat kantor (keterangan)',
              value: address ?? 'Belum diisi',
            ),
            const Divider(height: 24),
            OfficeInfoRow(
              icon: Icons.location_on_outlined,
              label: 'Titik acuan presensi (pin)',
              value: formatCoordinate(area.center),
            ),
            const Divider(height: 24),
            OfficeInfoRow(
              icon: Icons.radar_rounded,
              label: 'Radius presensi',
              value: '${area.radiusMeters.round()} m dari pin',
            ),
          ],
        ],
      ),
    );
  }
}
