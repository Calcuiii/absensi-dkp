import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'geofence.dart' show haversineMeters;
import 'laravel_gateway.dart';

/// Satu pembacaan lokasi perangkat.
class DeviceFix {
  const DeviceFix({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.isMocked,
    required this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double accuracy;
  final bool isMocked;
  final DateTime capturedAt;

  LatLng get point => LatLng(latitude, longitude);

  /// Jarak haversine ke [target] dalam meter (rumus yang sama dengan server).
  double distanceTo(LatLng target) => haversineMeters(point, target);
}

/// Pembaca lokasi yang bisa diganti di pengujian.
typedef DeviceLocator = Future<DeviceFix> Function();

/// Aliran bacaan lokasi yang bisa diganti di pengujian.
typedef DeviceFixStream = Stream<DeviceFix> Function();

Future<void> _ensureLocationAccess() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const ServiceFailure(
      'Aktifkan layanan lokasi perangkat terlebih dahulu.',
    );
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever ||
      permission == LocationPermission.denied) {
    throw const ServiceFailure(
      'Izinkan akses lokasi melalui pengaturan aplikasi.',
    );
  }
}

DeviceFix _fromPosition(Position position) => DeviceFix(
  latitude: position.latitude,
  longitude: position.longitude,
  accuracy: position.accuracy,
  isMocked: position.isMocked,
  capturedAt: position.timestamp,
);

/// Memeriksa layanan dan izin lokasi lalu membaca posisi akurasi tinggi sekali.
Future<DeviceFix> readDeviceLocation() async {
  await _ensureLocationAccess();
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.best,
      timeLimit: Duration(seconds: 20),
    ),
  );
  return _fromPosition(position);
}

/// Bacaan lokasi terus-menerus (akurasi terbaik, tanpa filter jarak) selama
/// didengarkan, agar akurasi bisa membaik sebelum presensi.
Stream<DeviceFix> watchDeviceLocation() async* {
  await _ensureLocationAccess();
  yield* Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
    ),
  ).map(_fromPosition);
}

/// Pesan yang ramah untuk galat pembacaan lokasi.
String locationErrorMessage(Object error) => switch (error) {
  ServiceFailure failure => failure.message,
  TimeoutException() => 'Lokasi belum ditemukan. Coba dari area terbuka.',
  _ => 'Lokasi perangkat belum dapat dibaca. Silakan coba kembali.',
};
