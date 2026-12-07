import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';

/// Zoom terdekat saat kamera menyesuaikan area. Pada zoom 20 di Surabaya,
/// 1 piksel ≈ 0,15 m sehingga lingkaran 2 m bergaris tengah ±27 piksel.
const areaFitMaxZoom = 20.0;

/// Ubin OSM tersedia sampai zoom 19; di atasnya ubin diperbesar.
const _tileNativeMaxZoom = 19;

/// Pengganti penyedia ubin untuk tes dan tangkapan layar (tanpa jaringan).
/// Kosong berarti ubin OpenStreetMap biasa.
@visibleForTesting
TileProvider? debugMapTileProvider;

/// Lapisan ubin OpenStreetMap yang dipakai semua peta aplikasi.
TileLayer osmTileLayer({ErrorTileCallBack? onError}) => TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'id.go.jatimprov.dkp.simelayur',
  maxNativeZoom: _tileNativeMaxZoom,
  maxZoom: 21,
  tileProvider: debugMapTileProvider,
  errorTileCallback: onError,
);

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
    this.showRoute = false,
    this.fitPadding,
    this.userInitials,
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

  /// Garis lurus dari posisi pengguna ke titik kantor.
  final bool showRoute;

  /// Jika diisi, kamera menampilkan seluruh lingkaran area (dan posisi
  /// pengguna) dengan ruang tepi ini, misalnya untuk peta layar penuh.
  final EdgeInsets? fitPadding;

  /// Inisial di penanda pengguna; kosong berarti titik biasa.
  final String? userInitials;

  @override
  State<AttendanceMapView> createState() => _AttendanceMapViewState();
}

class _AttendanceMapViewState extends State<AttendanceMapView> {
  bool _tileFailed = false;

  CameraFit? _cameraFit(LatLng office, LatLng? user) {
    final padding = widget.fitPadding;
    if (padding != null) {
      final radius = widget.radiusMeters;
      final latDelta = radius / 111320;
      final lngDelta =
          radius / (111320 * math.cos(office.latitude * math.pi / 180)).abs();
      return CameraFit.bounds(
        bounds: LatLngBounds.fromPoints([
          LatLng(office.latitude - latDelta, office.longitude - lngDelta),
          LatLng(office.latitude + latDelta, office.longitude + lngDelta),
          ?user,
        ]),
        padding: padding,
        maxZoom: areaFitMaxZoom,
      );
    }
    if (user != null && !widget.isUserInside) {
      return CameraFit.bounds(
        bounds: LatLngBounds.fromPoints([office, user]),
        padding: const EdgeInsets.all(46),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.userLocation;
    final officeLocation = widget.officeLocation;
    final radiusMeters = widget.radiusMeters;
    final officeName = widget.officeName;
    final isUserInside = widget.isUserInside;
    final areaColor = user == null || isUserInside
        ? AppColors.cardMid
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
                key: ValueKey((officeLocation, user, widget.fitPadding)),
                options: MapOptions(
                  backgroundColor: AppColors.glassMid,
                  initialCenter: user ?? officeLocation,
                  initialZoom: 16.5,
                  minZoom: 11,
                  maxZoom: 21,
                  initialCameraFit: _cameraFit(officeLocation, user),
                  interactionOptions: const InteractionOptions(
                    flags:
                        InteractiveFlag.pinchZoom |
                        InteractiveFlag.drag |
                        InteractiveFlag.doubleTapZoom,
                  ),
                ),
                children: [
                  osmTileLayer(
                    onError: (tile, error, stack) {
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
                        color: areaColor.withValues(alpha: .12),
                        borderColor: areaColor,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                  if (user != null && widget.showRoute)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [user, officeLocation],
                          strokeWidth: 5,
                          color: areaColor,
                          borderStrokeWidth: 3,
                          borderColor: AppColors.white,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      // Titik pusat tepat di koordinat kantor; lencana kantor
                      // berdiri di atasnya agar lingkaran kecil tidak tertutup.
                      Marker(
                        point: officeLocation,
                        width: 36,
                        height: 48,
                        alignment: Alignment.topCenter,
                        child: _MapMarker(
                          icon: Icons.apartment_rounded,
                          label: officeName,
                        ),
                      ),
                      Marker(
                        point: officeLocation,
                        width: 8,
                        height: 8,
                        child: const DecoratedBox(
                          key: ValueKey('office-center'),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.accentEnd,
                          ),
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
                                  color: AppColors.ink,
                                  borderRadius: BorderRadius.circular(999),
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
                          width: widget.userInitials == null ? 36 : 64,
                          height: widget.userInitials == null ? 36 : 64,
                          child: _UserDot(
                            inside: isUserInside,
                            initials: widget.userInitials,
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

/// Penanda kantor: lencana putih berikon gedung dengan tangkai yang ujungnya
/// tepat di titik pusat.
class _MapMarker extends StatelessWidget {
  const _MapMarker({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x4D1E46AA),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: SizedBox.square(
          dimension: 36,
          child: Icon(
            icon,
            color: AppColors.accentEnd,
            size: 20,
            semanticLabel: label,
          ),
        ),
      ),
      Container(width: 2, height: 12, color: AppColors.accentEnd),
    ],
  );
}

/// Penanda posisi pengguna: lingkaran bergradasi berbingkai putih dengan halo.
class _UserDot extends StatelessWidget {
  const _UserDot({required this.inside, this.initials});

  final bool inside;
  final String? initials;

  @override
  Widget build(BuildContext context) {
    final colors = inside
        ? const [Color(0xFF6E9BF0), AppColors.accentEnd]
        : const [Color(0xFFF07B6E), AppColors.danger];
    // Titik polos dibuat kecil agar tidak menutupi lingkaran radius 2 m.
    final size = initials == null ? 18.0 : 46.0;
    return Semantics(
      label: 'Posisi perangkat',
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.last.withValues(alpha: .18),
        ),
        child: Center(
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: const Alignment(-.77, -.64),
                end: const Alignment(.77, .64),
                colors: colors,
              ),
              border: Border.all(
                color: AppColors.white,
                width: initials == null ? 2 : 3,
              ),
            ),
            child: initials == null
                ? null
                : Text(
                    initials!,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
