import 'package:flutter/material.dart';

import '../../models/admin_office.dart';
import '../../services/geofence.dart' show formatMeters, haversineMeters;
import '../../services/laravel_gateway.dart' show ServiceFailure;
import 'admin_theme.dart';
import 'office_area_map.dart';
import 'office_area_screen.dart';

/// Layar Tinjau Perubahan: membandingkan area aktif dengan area baru, lalu
/// mengaktifkan area baru dalam satu langkah. Hasilnya dikembalikan lewat
/// `Navigator.pop` agar layar Area Presensi memperbarui tampilannya.
class OfficeAreaReviewScreen extends StatefulWidget {
  const OfficeAreaReviewScreen({
    super.key,
    required this.current,
    required this.draft,
    required this.source,
    this.onSessionEnded,
  });

  final AdminOffice current;
  final OfficeAreaDraft draft;
  final AdminOfficeSource source;
  final ValueChanged<String>? onSessionEnded;

  @override
  State<OfficeAreaReviewScreen> createState() => _OfficeAreaReviewScreenState();
}

class _OfficeAreaReviewScreenState extends State<OfficeAreaReviewScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _activate() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await widget.source.activateAdminOffice(widget.draft);
      if (mounted) Navigator.of(context).pop(updated);
    } catch (error) {
      if (!mounted) return;
      if (error is ServiceFailure && error.sessionEnded) {
        widget.onSessionEnded?.call(error.message);
        return;
      }
      setState(
        () => _error = error is ServiceFailure
            ? error.message
            : 'Area baru belum dapat diaktifkan. Coba kembali.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: adminTheme,
    child: Builder(builder: _build),
  );

  Widget _build(BuildContext context) {
    final current = widget.current;
    final draft = widget.draft;
    final center = current.center;
    final radius = current.radius;
    final shift = center == null ? null : haversineMeters(center, draft.point);
    final addressChanged = draft.address != (current.address ?? '');
    final moved = shift == null || shift >= samePointMeters;
    return Scaffold(
      appBar: AppBar(title: const Text('Tinjau Perubahan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          OfficeCompareMap(
            current: center,
            currentRadius: radius?.toDouble(),
            next: draft.point,
            nextRadius: draft.radius.toDouble(),
          ),
          const SizedBox(height: 14),
          AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Change(
                  title: 'Alamat kantor',
                  status: addressChanged ? 'Diperbarui' : 'Tidak berubah',
                  changed: addressChanged,
                  before: current.address ?? 'Belum diisi',
                  after: draft.address.isEmpty ? 'Belum diisi' : draft.address,
                  showAfter: addressChanged,
                ),
                const Divider(height: 28),
                _Change(
                  title: 'Titik acuan (pin)',
                  status: shift == null
                      ? 'Titik baru'
                      : moved
                      ? 'Bergeser ${formatMeters(shift)} m'
                      : 'Tidak berubah',
                  changed: moved,
                  before: center == null
                      ? 'Belum ada'
                      : formatCoordinate(center),
                  after: formatCoordinate(draft.point),
                  showAfter: moved,
                ),
                const Divider(height: 28),
                _RadiusChange(before: radius, after: draft.radius),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AdminColors.paleBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: AdminColors.ocean,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Setelah area baru diaktifkan, presensi masuk dan pulang '
                    'berikutnya memakai titik dan radius baru. Presensi yang '
                    'sudah tercatat tidak berubah.',
                    style: TextStyle(
                      color: AdminColors.navy,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: const TextStyle(
                  color: AdminColors.danger,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: OfficeBottomBar(
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminColors.ocean,
                    side: const BorderSide(color: AdminColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: const Text('Kembali'),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: OfficePrimaryButton(
                label: 'Aktifkan Area Baru',
                busy: _busy,
                onPressed: _activate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Change extends StatelessWidget {
  const _Change({
    required this.title,
    required this.status,
    required this.changed,
    required this.before,
    required this.after,
    required this.showAfter,
  });

  final String title;
  final String status;
  final bool changed;
  final String before;
  final String after;
  final bool showAfter;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Title(title: title, status: status, changed: changed),
      const SizedBox(height: 10),
      _Value(label: 'Saat ini', value: before, muted: showAfter),
      if (showAfter) ...[
        const SizedBox(height: 8),
        _Value(label: 'Baru', value: after),
      ],
    ],
  );
}

class _RadiusChange extends StatelessWidget {
  const _RadiusChange({required this.before, required this.after});

  final int? before;
  final int after;

  @override
  Widget build(BuildContext context) {
    final changed = before != after;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Title(
          title: 'Radius presensi',
          status: changed ? 'Diperbarui' : 'Tidak berubah',
          changed: changed,
        ),
        const SizedBox(height: 8),
        Text(
          before == null
              ? '$after m'
              : changed
              ? '$before m → $after m'
              : '$after m',
          key: const ValueKey('office-radius-change'),
          style: const TextStyle(
            color: AdminColors.navy,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({
    required this.title,
    required this.status,
    required this.changed,
  });

  final String title;
  final String status;
  final bool changed;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            color: AdminColors.navy,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      Text(
        status,
        style: TextStyle(
          color: changed ? AdminColors.ocean : AdminColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _Value extends StatelessWidget {
  const _Value({required this.label, required this.value, this.muted = false});

  final String label;
  final String value;
  final bool muted;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 64,
        child: Text(
          label,
          style: const TextStyle(
            color: AdminColors.muted,
            fontSize: 12,
            height: 1.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Expanded(
        child: Text(
          value,
          softWrap: true,
          style: TextStyle(
            color: muted ? AdminColors.muted : AdminColors.navy,
            fontSize: 13,
            height: 1.4,
            fontWeight: muted ? FontWeight.w600 : FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}
