import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:si_melayur/services/geofence.dart';
import 'package:si_melayur/widgets/attendance_map_view.dart';

// Titik kantor sama dengan .env produksi; radius 2 m.
const _office = LatLng(-7.3285857, 112.729431);

LatLng _north(double meters) => LatLng(
  _office.latitude + meters / earthRadiusMeters * 180 / math.pi,
  _office.longitude,
);

Future<MapCamera> _show(WidgetTester tester, LatLng? user) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AttendanceMapView(
          height: 800,
          borderRadius: 0,
          showCaption: false,
          officeLocation: _office,
          radiusMeters: 2,
          userLocation: user,
          fitPadding: const EdgeInsets.fromLTRB(40, 120, 40, 380),
        ),
      ),
    ),
  );
  await tester.pump();
  return MapCamera.of(
    tester.element(find.byKey(const ValueKey('office-center'))),
  );
}

void main() {
  testWidgets('lingkaran berpusat di kantor dengan radius meter dari API', (
    tester,
  ) async {
    final user = _north(1);
    final camera = await _show(tester, user);

    final circle = tester
        .widget<CircleLayer>(find.byType(CircleLayer))
        .circles
        .single;
    expect(circle.point, _office);
    expect(circle.radius, 2);
    expect(circle.useRadiusInMeter, isTrue);

    final markers = tester
        .widgetList<MarkerLayer>(find.byType(MarkerLayer))
        .expand((layer) => layer.markers)
        .toList();
    // Lencana kantor, titik pusat kantor, dan posisi peserta terpisah.
    expect(markers.where((m) => m.point == _office), hasLength(2));
    expect(markers.where((m) => m.point == user), hasLength(1));

    // Dekat: kamera memakai zoom dekat agar lingkaran 2 m terlihat.
    expect(camera.zoom, areaFitMaxZoom);
    final metersPerPixel =
        156543.03392 *
        math.cos(_office.latitude * math.pi / 180) /
        math.pow(2, camera.zoom);
    expect(2 * 2 / metersPerPixel, greaterThan(24));
  });

  testWidgets('peserta jauh: kantor dan peserta tetap sama-sama terlihat', (
    tester,
  ) async {
    final user = _north(300);
    final camera = await _show(tester, user);
    expect(camera.zoom, lessThan(areaFitMaxZoom));
    expect(camera.visibleBounds.contains(_office), isTrue);
    expect(camera.visibleBounds.contains(user), isTrue);
  });

  testWidgets('tanpa posisi peserta, kamera tetap di kantor', (tester) async {
    final camera = await _show(tester, null);
    expect(camera.zoom, areaFitMaxZoom);
    expect(camera.visibleBounds.contains(_office), isTrue);
  });
}
