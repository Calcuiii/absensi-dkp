import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';

class AttendanceMapView extends StatefulWidget {
  const AttendanceMapView({
    super.key,
    this.officeLocation = const LatLng(-7.328587, 112.729360),
    this.userLocation,
    this.radiusMeters = 100.0,
    this.isUserInside = true,
    this.officeName = 'DKP Provinsi Jawa Timur',
    this.height = 240,
    this.borderRadius = 12,
    this.showCaption = true,
    this.userCaption,
  });

  final LatLng officeLocation;
  final LatLng? userLocation;
  final double radiusMeters;
  final bool isUserInside;
  final String officeName;
  final double height;
  final double borderRadius;

  /// Teks radius & atribusi di bawah peta. Matikan jika layar menampilkannya sendiri.
  final bool showCaption;

  /// Label kecil di bawah titik pengguna, misalnya "Kamu · 12 m dari kantor".
  final String? userCaption;

  @override
  State<AttendanceMapView> createState() => _AttendanceMapViewState();
}

class _AttendanceMapViewState extends State<AttendanceMapView> {
  bool _tileFailed = false;

  @override
  Widget build(BuildContext context) {
    final user = widget.userLocation;
    final officeLocation = widget.officeLocation;
    final radiusMeters = widget.radiusMeters;
    final officeName = widget.officeName;
    final isUserInside = widget.isUserInside;
    final areaColor = user == null || isUserInside
        ? const Color(0xFF0284C7)
        : AppColors.danger;
    return Semantics(
      label: 'Peta $officeName. Radius ${radiusMeters.round()} meter.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: SizedBox(
              height: widget.height,
              child: FlutterMap(
                key: ValueKey((officeLocation, user)),
                options: MapOptions(
                  backgroundColor: AppColors.paleBlue,
                  initialCenter: user ?? officeLocation,
                  initialZoom: 16.5,
                  minZoom: 11,
                  maxZoom: 19,
                  initialCameraFit: user != null && !isUserInside
                      ? CameraFit.bounds(
                          bounds: LatLngBounds.fromPoints([
                            officeLocation,
                            user,
                          ]),
                          padding: const EdgeInsets.all(46),
                        )
                      : null,
                  interactionOptions: const InteractionOptions(
                    flags:
                        InteractiveFlag.pinchZoom |
                        InteractiveFlag.drag |
                        InteractiveFlag.doubleTapZoom,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'id.go.jatimprov.dkp.simelayur',
                    maxNativeZoom: 19,
                    errorTileCallback: (tile, error, stack) {
                      if (mounted && !_tileFailed) {
                        setState(() => _tileFailed = true);
                      }
                    },
                  ),
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: officeLocation,
                        radius: radiusMeters,
                        useRadiusInMeter: true,
                        color: (isUserInside ? AppColors.cyan : areaColor)
                            .withValues(alpha: .14),
                        borderColor: areaColor,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: officeLocation,
                        width: 36,
                        height: 36,
                        child: _MapMarker(
                          icon: Icons.location_on_rounded,
                          color: AppColors.navy,
                          label: officeName,
                        ),
                      ),
                      if (user != null && widget.userCaption != null)
                        Marker(
                          point: user,
                          width: 200,
                          height: 120,
                          child: Column(
                            children: [
                              const SizedBox(height: 90),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.navy,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  widget.userCaption!,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (user != null)
                        Marker(
                          point: user,
                          width: 58,
                          height: 58,
                          child: _UserDot(
                            color: isUserInside
                                ? AppColors.navy
                                : AppColors.danger,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (widget.showCaption) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  'Radius ${radiusMeters.round()} m',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
                const Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ],
          if (_tileFailed && widget.showCaption)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Sebagian peta dasar gagal dimuat. Batas area tetap terlihat.',
                style: TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

class _MapMarker extends StatelessWidget {
  const _MapMarker({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color,
      border: Border.all(color: AppColors.white, width: 2),
    ),
    child: Icon(icon, color: AppColors.white, size: 18, semanticLabel: label),
  );
}

/// Titik posisi pengguna: lingkaran berbingkai putih dengan halo cyan.
class _UserDot extends StatelessWidget {
  const _UserDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Posisi perangkat',
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.cyan.withValues(alpha: .25),
      ),
      child: Center(
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: AppColors.white, width: 4),
          ),
        ),
      ),
    ),
  );
}
