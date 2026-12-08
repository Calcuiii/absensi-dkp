import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../models/admin_office.dart';
import '../../services/device_location.dart';
import '../../services/geofence.dart' show formatMeters, haversineMeters;
import '../../services/office_address_search.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';
import 'office_area_map.dart';
import 'office_area_review_screen.dart';
import 'office_area_screen.dart';

/// Layar Ubah Area Presensi: alamat, titik acuan (pin), dan radius baru.
/// Area aktif tidak berubah sampai admin mengaktifkan di layar Tinjau.
class OfficeAreaEditScreen extends StatefulWidget {
  const OfficeAreaEditScreen({
    super.key,
    required this.office,
    required this.source,
    this.locate = readDeviceLocation,
    this.onSessionEnded,
  });

  final AdminOffice office;
  final AdminOfficeSource source;
  final DeviceLocator locate;
  final ValueChanged<String>? onSessionEnded;

  @override
  State<OfficeAreaEditScreen> createState() => _OfficeAreaEditScreenState();
}

class _OfficeAreaEditScreenState extends State<OfficeAreaEditScreen> {
  late final _address = TextEditingController(
    text: widget.office.address ?? '',
  );
  late final _radius = TextEditingController(
    text: '${widget.office.radius ?? 2}',
  );
  late LatLng _point = widget.office.center ?? fallbackOfficePoint;
  int _mapRevision = 0;
  bool _searchingAddress = false;
  String? _addressSearchStatus;

  @override
  void initState() {
    super.initState();
    _address.addListener(_addressChanged);
    _radius.addListener(_changed);
  }

  @override
  void dispose() {
    _address.dispose();
    _radius.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  void _addressChanged() => setState(() => _addressSearchStatus = null);

  AdminOffice get _office => widget.office;

  String? get _radiusError =>
      radiusError(_radius.text, min: _office.minRadius, max: _office.maxRadius);

  int? get _radiusValue =>
      _radiusError == null ? int.parse(_radius.text.trim()) : null;

  double get _shift {
    final center = _office.center;
    return center == null ? 0 : haversineMeters(center, _point);
  }

  bool get _hasChanges =>
      _address.text.trim() != (_office.address ?? '') ||
      _office.center == null ||
      _shift >= samePointMeters ||
      _radiusValue != _office.radius;

  bool get _canReview =>
      !_searchingAddress &&
      _radiusValue != null &&
      _address.text.trim().length <= maxOfficeAddressLength &&
      _hasChanges;

  void _step(int delta) {
    final current = int.tryParse(_radius.text.trim()) ?? _office.radius ?? 2;
    final next = (current + delta).clamp(_office.minRadius, _office.maxRadius);
    _radius.value = TextEditingValue(
      text: '$next',
      selection: TextSelection.collapsed(offset: '$next'.length),
    );
  }

  Future<void> _findAddress() async {
    final query = _address.text.trim();
    if (query.isEmpty || _searchingAddress) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _searchingAddress = true;
      _addressSearchStatus = null;
    });
    try {
      final matches = await searchOfficeAddress(query);
      if (!mounted || query != _address.text.trim()) return;
      if (matches.isEmpty) {
        setState(
          () => _addressSearchStatus =
              'Alamat tidak ditemukan. Lengkapi alamat atau geser peta.',
        );
        return;
      }

      if (matches.length > 1) setState(() => _searchingAddress = false);
      final selected = matches.length == 1
          ? matches.single
          : await showDialog<OfficeAddressMatch>(
              context: context,
              builder: (context) => SimpleDialog(
                title: const Text('Pilih hasil pencarian'),
                children: [
                  for (final match in matches)
                    SimpleDialogOption(
                      onPressed: () => Navigator.of(context).pop(match),
                      child: Text(match.label),
                    ),
                ],
              ),
            );
      if (!mounted || selected == null || query != _address.text.trim()) return;
      setState(() {
        _point = selected.point;
        _mapRevision++;
        _addressSearchStatus =
            'Pin diarahkan ke hasil pencarian. Periksa posisinya di peta.';
      });
    } catch (_) {
      if (!mounted || query != _address.text.trim()) return;
      setState(
        () => _addressSearchStatus =
            'Pencarian alamat belum tersedia. Coba lagi atau geser peta.',
      );
    } finally {
      if (mounted && _searchingAddress) {
        setState(() => _searchingAddress = false);
      }
    }
  }

  Future<void> _review() async {
    final radius = _radiusValue;
    if (!_canReview || radius == null) return;
    FocusScope.of(context).unfocus();
    final updated = await Navigator.of(context).push<AdminOffice>(
      MaterialPageRoute(
        builder: (_) => OfficeAreaReviewScreen(
          current: _office,
          draft: OfficeAreaDraft(
            address: _address.text.trim(),
            point: _point,
            radius: radius,
          ),
          source: widget.source,
          onSessionEnded: widget.onSessionEnded,
        ),
      ),
    );
    if (updated != null && mounted) Navigator.of(context).pop(updated);
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: adminTheme,
    child: Builder(builder: _build),
  );

  Widget _build(BuildContext context) {
    final error = _radiusError;
    final current = _office.radius;
    final center = _office.center;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Tutup',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Ubah Area Presensi'),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            const _SectionHeader(
              title: 'Alamat kantor',
              chip: AdminChip(label: 'Keterangan', color: AdminColors.grey),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('office-address'),
              controller: _address,
              minLines: 3,
              maxLines: 3,
              maxLength: maxOfficeAddressLength,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              scrollPadding: const EdgeInsets.only(bottom: 120),
              style: const TextStyle(
                color: AdminColors.navy,
                fontSize: 14,
                height: 1.4,
              ),
              decoration: const InputDecoration(
                hintText: 'Contoh: Jl. Ahmad Yani No. 152 B, Surabaya',
                counterText: '',
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: _searchingAddress || _address.text.trim().isEmpty
                    ? null
                    : _findAddress,
                icon: _searchingAddress
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search_rounded),
                label: Text(
                  _searchingAddress ? 'Mencari alamat…' : 'Cari Alamat',
                ),
              ),
            ),
            Semantics(
              liveRegion: true,
              child: _Helper(
                _addressSearchStatus ??
                    'Cari alamat untuk mengarahkan pin di peta.',
              ),
            ),
            const SizedBox(height: 24),
            const _SectionHeader(
              title: 'Titik acuan presensi',
              chip: AdminChip(
                label: 'Dipakai hitung jarak',
                color: AdminColors.ocean,
              ),
            ),
            const SizedBox(height: 8),
            OfficePickerMap(
              key: ValueKey(_mapRevision),
              initialCenter: _point,
              radius: (_radiusValue ?? current ?? 2).toDouble(),
              active: center,
              activeRadius: current?.toDouble(),
              locate: widget.locate,
              onCenterChanged: (point) => setState(() => _point = point),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  size: 16,
                  color: AdminColors.ocean,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    formatCoordinate(_point),
                    key: const ValueKey('office-new-point'),
                    style: const TextStyle(
                      color: AdminColors.navy,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (center != null)
                  Text(
                    _shift < samePointMeters
                        ? 'Sama dengan pin aktif'
                        : '${formatMeters(_shift)} m dari pin aktif',
                    style: const TextStyle(
                      color: AdminColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            const _Helper(
              'Taruh ujung pin di pintu masuk kantor. Jarak peserta dihitung '
              'dari titik ini, bukan dari alamat.',
            ),
            const SizedBox(height: 24),
            const _SectionHeader(title: 'Radius presensi'),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StepButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Kurangi radius',
                  onPressed: () => _step(-1),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const ValueKey('office-radius'),
                    controller: _radius,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    scrollPadding: const EdgeInsets.only(bottom: 120),
                    style: const TextStyle(
                      color: AdminColors.navy,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 13,
                      ),
                      suffixText: 'm',
                      suffixStyle: const TextStyle(
                        color: AdminColors.muted,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      enabledBorder: error == null
                          ? null
                          : OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AdminColors.danger,
                              ),
                            ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: error == null
                              ? AdminColors.ocean
                              : AdminColors.danger,
                          width: 1.6,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _StepButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Tambah radius',
                  onPressed: () => _step(1),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (error != null)
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: const TextStyle(
                    color: AdminColors.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            _Helper(
              'Isi ${_office.minRadius}–${_office.maxRadius} m.'
              '${current == null ? '' : ' Radius aktif saat ini $current m.'}',
            ),
          ],
        ),
      ),
      bottomNavigationBar: OfficeBottomBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Area aktif belum berubah sampai Anda mengaktifkan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AdminColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            OfficePrimaryButton(
              label: 'Tinjau Perubahan',
              onPressed: _canReview ? _review : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.chip});

  final String title;
  final Widget? chip;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(
        child: Text(
          title,
          style: const TextStyle(
            color: AdminColors.navy,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      if (chip != null) ...[const SizedBox(width: 8), chip!],
    ],
  );
}

class _Helper extends StatelessWidget {
  const _Helper(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(color: AdminColors.muted, fontSize: 12, height: 1.4),
  );
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 52,
    child: Material(
      color: AdminColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AdminColors.border),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: AdminColors.ocean),
      ),
    ),
  );
}
