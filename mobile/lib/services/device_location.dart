import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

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

  /// Jarak garis lurus ke [target] dalam meter.
  double distanceTo(LatLng target) =>
      const Distance().as(LengthUnit.Meter, point, target);
}

/// Pembaca lokasi yang bisa diganti di pengujian.
typedef DeviceLocator = Future<DeviceFix> Function();

/// Memeriksa layanan dan izin lokasi lalu membaca posisi akurasi tinggi.
Future<DeviceFix> readDeviceLocation() async {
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
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 20),
    ),
  );
  return DeviceFix(
    latitude: position.latitude,
    longitude: position.longitude,
    accuracy: position.accuracy,
    isMocked: position.isMocked,
    capturedAt: position.timestamp,
  );
}

/// Pesan yang ramah untuk galat pembacaan lokasi.
String locationErrorMessage(Object error) => switch (error) {
  ServiceFailure failure => failure.message,
  TimeoutException() => 'Lokasi belum ditemukan. Coba dari area terbuka.',
  _ => 'Lokasi perangkat belum dapat dibaca. Silakan coba kembali.',
};
