import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../services/device_location.dart';
import '../../services/geofence.dart' show haversineMeters;
import '../../services/laravel_gateway.dart' show ServiceFailure;
import '../../widgets/attendance_map_view.dart';
import 'admin_theme.dart';

/// Abu-abu lingkaran area aktif (putus-putus) di peta ubah dan tinjau.
const activeAreaColor = Color(0xFF64748B);

/// Jarak di bawah ini dianggap pin tidak bergeser (pembulatan koordinat).
const samePointMeters = 0.05;

/// Titik-titik keliling lingkaran [radius] meter di sekitar [center], untuk
/// digambar sebagai garis putus-putus (CircleMarker tidak mendukung pola).
List<LatLng> circlePoints(LatLng center, double radius, {int steps = 72}) {
  final latDelta = radius / 111320;
  final lngDelta =
      radius / (111320 * math.cos(center.latitude * math.pi / 180)).abs();
  return [
    for (var i = 0; i <= steps; i++)
      LatLng(
        center.latitude + latDelta * math.sin(2 * math.pi * i / steps),
        center.longitude + lngDelta * math.cos(2 * math.pi * i / steps),
      ),
  ];
}

/// Batas yang memuat semua lingkaran, untuk menyesuaikan kamera.
LatLngBounds circleBounds(List<(LatLng, double)> circles) =>
    LatLngBounds.fromPoints([
      for (final (center, radius) in circles) ...[
        ...circlePoints(center, radius, steps: 4),
        center,
      ],
    ]);

CircleMarker _newCircle(LatLng center, double radius) => CircleMarker(
  point: center,
  radius: radius,
  useRadiusInMeter: true,
  color: AdminColors.ocean.withValues(alpha: .2),
  borderColor: AdminColors.ocean,
  borderStrokeWidth: 2,
);

Polyline _activeCircle(LatLng center, double radius) => Polyline(
  points: circlePoints(center, radius),
  color: activeAreaColor,
  strokeWidth: 2,
  pattern: StrokePattern.dashed(segments: const [7, 5]),
);

/// Pin peta: ujung bawah tepat di titik acuan.
class OfficePin extends StatelessWidget {
  const OfficePin({super.key, this.color = AdminColors.ocean});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 40,
    height: 80,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          top: 2,
          child: Icon(
            Icons.location_on,
            size: 40,
            color: color,
            shadows: const [Shadow(color: Color(0x40000000), blurRadius: 6)],
          ),
        ),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: AdminColors.white,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
          ),
        ),
      ],
    ),
  );
}

class _MapPill extends StatelessWidget {
  const _MapPill({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AdminColors.white.withValues(alpha: .94),
      borderRadius: BorderRadius.circular(999),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F0C2340),
          blurRadius: 8,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          color: AdminColors.navy,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
        child: child,
      ),
    ),
  );
}

const _attribution = Positioned(
  right: 8,
  bottom: 6,
  child: Text(
    '© OpenStreetMap',
    style: TextStyle(
      color: AdminColors.muted,
      fontSize: 9,
      fontWeight: FontWeight.w600,
      backgroundColor: Color(0xB3FFFFFF),
    ),
  ),
);

/// Peta pemilih titik: pin tetap di tengah, admin menggeser peta. Pusat
/// kamera dilaporkan lewat [onCenterChanged] setiap kali peta bergerak.
class OfficePickerMap extends StatefulWidget {
  const OfficePickerMap({
    super.key,
    required this.initialCenter,
    required this.radius,
    required this.onCenterChanged,
    this.active,
    this.activeRadius,
    this.locate = readDeviceLocation,
    this.height = 200,
  });

  final LatLng initialCenter;

  /// Radius baru (meter) yang digambar mengikuti pin.
  final double radius;
  final ValueChanged<LatLng> onCenterChanged;

  /// Titik dan radius area aktif saat ini, digambar putus-putus.
  final LatLng? active;
  final double? activeRadius;
  final DeviceLocator locate;
  final double height;

  @override
  State<OfficePickerMap> createState() => _OfficePickerMapState();
}

class _OfficePickerMapState extends State<OfficePickerMap> {
  final _map = MapController();
  late LatLng _center = widget.initialCenter;
  bool _locating = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _moved(MapCamera camera, bool hasGesture) {
    if (haversineMeters(camera.center, _center) < 0.001) return;
    setState(() => _center = camera.center);
    widget.onCenterChanged(camera.center);
  }

  void _zoom(double delta) {
    final camera = _map.camera;
    _map.move(camera.center, (camera.zoom + delta).clamp(11, 21).toDouble());
  }

  Future<void> _locateMe() async {
    if (_locating) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);
    try {
      final fix = await widget.locate();
      if (!mounted) return;
      _map.move(fix.point, math.max(_map.camera.zoom, 19));
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Peta dipindah ke lokasi Anda (akurasi ±${fix.accuracy.round()} m).',
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error is ServiceFailure
                ? error.message
                : 'Lokasi perangkat belum ditemukan. Geser peta secara manual.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    final activeRadius = widget.activeRadius;
    final showActive =
        active != null &&
        activeRadius != null &&
        haversineMeters(active, _center) >= samePointMeters;
    return Semantics(
      label:
          'Peta titik acuan presensi. Geser peta untuk memindahkan pin. '
          'Radius ${widget.radius.round()} meter.',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              FlutterMap(
                mapController: _map,
                options: MapOptions(
                  backgroundColor: AdminColors.paleBlue,
                  initialCenter: widget.initialCenter,
                  initialZoom: 18,
                  minZoom: 11,
                  maxZoom: 21,
                  initialCameraFit: CameraFit.bounds(
                    bounds: circleBounds([
                      (widget.initialCenter, widget.radius),
                    ]),
                    padding: const EdgeInsets.all(48),
                    maxZoom: areaFitMaxZoom,
                  ),
                  onPositionChanged: _moved,
                  interactionOptions: const InteractionOptions(
                    flags:
                        InteractiveFlag.pinchZoom |
                        InteractiveFlag.drag |
                        InteractiveFlag.doubleTapZoom,
                  ),
                ),
                children: [
                  osmTileLayer(),
                  if (showActive)
                    PolylineLayer(
                      polylines: [_activeCircle(active, activeRadius)],
                    ),
                  CircleLayer(circles: [_newCircle(_center, widget.radius)]),
                  if (showActive)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: active,
                          width: 8,
                          height: 8,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: activeAreaColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Marker(
                          point: active,
                          width: 80,
                          height: 28,
                          alignment: const Alignment(0, -1.9),
                          child: const Center(
                            child: _MapPill(
                              child: Text(
                                'pin aktif',
                                style: TextStyle(
                                  color: activeAreaColor,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const IgnorePointer(
                child: Center(
                  child: OfficePin(key: ValueKey('office-picker-pin')),
                ),
              ),
              const Positioned(
                left: 8,
                top: 8,
                child: IgnorePointer(
                  child: _MapPill(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.open_with_rounded,
                          size: 13,
                          color: AdminColors.ocean,
                        ),
                        SizedBox(width: 4),
                        Text('Geser peta, pin tetap di tengah'),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Material(
                  color: AdminColors.white,
                  elevation: 1,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _ZoomButton(
                        icon: Icons.add,
                        tooltip: 'Perbesar peta',
                        onPressed: () => _zoom(1),
                      ),
                      Container(
                        width: 24,
                        height: 1,
                        color: AdminColors.border,
                      ),
                      _ZoomButton(
                        icon: Icons.remove,
                        tooltip: 'Perkecil peta',
                        onPressed: () => _zoom(-1),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 8,
                bottom: 8,
                child: Material(
                  color: AdminColors.white,
                  elevation: 1,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: _locating ? null : _locateMe,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _locating
                              ? const SizedBox.square(
                                  dimension: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  Icons.my_location_rounded,
                                  size: 15,
                                  color: AdminColors.ocean,
                                ),
                          const SizedBox(width: 6),
                          const Text(
                            'Lokasi saya',
                            style: TextStyle(
                              color: AdminColors.ocean,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _attribution,
            ],
          ),
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon, size: 20, color: AdminColors.navy),
    constraints: const BoxConstraints.tightFor(width: 40, height: 40),
    padding: EdgeInsets.zero,
  );
}

/// Peta kecil di layar Tinjau Perubahan: area aktif putus-putus dan area baru
/// biru, kamera memuat keduanya.
class OfficeCompareMap extends StatelessWidget {
  const OfficeCompareMap({
    super.key,
    required this.current,
    required this.currentRadius,
    required this.next,
    required this.nextRadius,
    this.height = 140,
  });

  final LatLng? current;
  final double? currentRadius;
  final LatLng next;
  final double nextRadius;
  final double height;

  @override
  Widget build(BuildContext context) {
    final current = this.current;
    final currentRadius = this.currentRadius;
    final hasCurrent = current != null && currentRadius != null;
    return Semantics(
      label: 'Peta perbandingan area presensi saat ini dan area baru.',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: height,
          child: Stack(
            children: [
              FlutterMap(
                options: MapOptions(
                  backgroundColor: AdminColors.paleBlue,
                  initialCenter: next,
                  initialZoom: 18,
                  minZoom: 11,
                  maxZoom: 21,
                  initialCameraFit: CameraFit.bounds(
                    bounds: circleBounds([
                      (next, nextRadius),
                      if (hasCurrent) (current, currentRadius),
                    ]),
                    padding: const EdgeInsets.all(28),
                    maxZoom: areaFitMaxZoom,
                  ),
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                  ),
                ),
                children: [
                  osmTileLayer(),
                  if (hasCurrent)
                    PolylineLayer(
                      polylines: [_activeCircle(current, currentRadius)],
                    ),
                  CircleLayer(circles: [_newCircle(next, nextRadius)]),
                  MarkerLayer(
                    markers: [
                      if (hasCurrent)
                        Marker(
                          point: current,
                          width: 8,
                          height: 8,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: activeAreaColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      Marker(
                        point: next,
                        width: 40,
                        height: 80,
                        child: const OfficePin(),
                      ),
                    ],
                  ),
                ],
              ),
              const Positioned(
                left: 8,
                top: 8,
                child: _MapPill(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LegendLine(dashed: true),
                      SizedBox(width: 5),
                      Text('Saat ini'),
                      SizedBox(width: 10),
                      _LegendLine(dashed: false),
                      SizedBox(width: 5),
                      Text('Baru'),
                    ],
                  ),
                ),
              ),
              _attribution,
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({required this.dashed});

  final bool dashed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 16,
    height: 3,
    child: dashed
        ? Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 3; i++)
                Container(width: 4, height: 3, color: activeAreaColor),
            ],
          )
        : const ColoredBox(color: AdminColors.ocean),
  );
}
