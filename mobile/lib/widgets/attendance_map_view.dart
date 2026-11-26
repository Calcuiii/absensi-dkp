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
  });

  final LatLng officeLocation;
  final LatLng? userLocation;
  final double radiusMeters;
  final bool isUserInside;
  final String officeName;
  final double height;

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
    final areaColor = user == null
        ? AppColors.ocean
        : isUserInside
        ? AppColors.success
        : AppColors.danger;
    return Semantics(
      label: 'Peta $officeName. Radius ${radiusMeters.round()} meter.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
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
                        color: areaColor.withValues(alpha: .18),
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
                      if (user != null)
                        Marker(
                          point: user,
                          width: 30,
                          height: 30,
                          child: _MapMarker(
                            icon: Icons.person_rounded,
                            color: areaColor,
                            label: 'Posisi perangkat',
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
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
          if (_tileFailed)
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
