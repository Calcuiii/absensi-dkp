import 'dart:async';
import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import 'device_location.dart';
import 'laravel_gateway.dart' show ServiceFailure;

/// Jari-jari bumi untuk haversine; sama dengan server Laravel.
const earthRadiusMeters = 6371000.0;

/// Toleransi galat pembulatan di batas radius (1 mm); sama dengan server.
const boundaryToleranceMeters = 0.001;

/// Umur maksimum bacaan GPS; sama dengan `MAX_AGE_MS` di server.
const maxFixAge = Duration(seconds: 60);

/// Selisih jam perangkat yang masih diterima; sama dengan `MAX_CLOCK_SKEW_MS`.
const maxClockSkew = Duration(seconds: 15);

/// Jarak haversine dalam meter, tanpa pembulatan.
double haversineMeters(LatLng from, LatLng to) {
  double rad(double degrees) => degrees * math.pi / 180;
  final dLat = rad(from.latitude - to.latitude);
  final dLng = rad(from.longitude - to.longitude);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(to.latitude)) *
          math.cos(rad(from.latitude)) *
          math.pow(math.sin(dLng / 2), 2);
  return earthRadiusMeters * 2 * math.asin(math.sqrt(h.clamp(0, 1)));
}

/// Area presensi dari respons server (`office`): satu sumber untuk peta dan
/// keputusan aplikasi.
class OfficeArea {
  const OfficeArea({
    required this.center,
    required this.radiusMeters,
    required this.maxAccuracyMeters,
  });

  final LatLng center;
  final double radiusMeters;

  /// Batas akurasi GPS dari server. Tanpa nilai ini area dianggap belum
  /// disiapkan: aplikasi tidak memakai batas bawaan diam-diam.
  final double maxAccuracyMeters;

  static OfficeArea? fromJson(Map<String, dynamic>? office) {
    final lat = office?['latitude'];
    final lng = office?['longitude'];
    final radius = office?['radiusMeters'];
    final accuracy = office?['maxAccuracyMeters'];
    if (lat is! num ||
        lng is! num ||
        radius is! num ||
        radius <= 0 ||
        accuracy is! num ||
        accuracy <= 0) {
      return null;
    }
    return OfficeArea(
      center: LatLng(lat.toDouble(), lng.toDouble()),
      radiusMeters: radius.toDouble(),
      maxAccuracyMeters: accuracy.toDouble(),
    );
  }

  bool accurateEnough(DeviceFix fix) => fix.accuracy <= maxAccuracyMeters;
}

enum GeofenceState { noFix, stale, mocked, waitingAccuracy, inside, outside }

class GeofenceCheck {
  const GeofenceCheck(this.state, {this.distance, this.accuracy});

  final GeofenceState state;
  final double? distance;
  final double? accuracy;

  bool get canAttend => state == GeofenceState.inside;
}

/// Bacaan lebih tua dari [maxFixAge] (atau terlalu jauh di masa depan)
/// tidak boleh dipakai untuk presensi.
bool isStale(DeviceFix fix, DateTime now) {
  final age = now.difference(fix.capturedAt);
  return age > maxFixAge || age < -maxClockSkew;
}

/// Urutan sama dengan server: usang, lokasi palsu, akurasi, lalu jarak.
/// Bacaan yang belum akurat tidak dinilai di dalam/di luar area.
GeofenceCheck evaluateGeofence(
  OfficeArea area,
  DeviceFix? fix, {
  DateTime? now,
}) {
  if (fix == null) return const GeofenceCheck(GeofenceState.noFix);
  final distance = haversineMeters(fix.point, area.center);
  final state = isStale(fix, now ?? DateTime.now())
      ? GeofenceState.stale
      : fix.isMocked
      ? GeofenceState.mocked
      : !area.accurateEnough(fix)
      ? GeofenceState.waitingAccuracy
      : distance <= area.radiusMeters + boundaryToleranceMeters
      ? GeofenceState.inside
      : GeofenceState.outside;
  return GeofenceCheck(state, distance: distance, accuracy: fix.accuracy);
}

/// Format meter: dua desimal di bawah 10 m, bilangan bulat di atasnya.
String formatMeters(double meters) {
  if (meters >= 10) return '${meters.round()}';
  final text = meters.toStringAsFixed(2).replaceAll('.', ',');
  return text.replaceFirst(RegExp(r',?0+$'), '');
}

/// Pesan penolakan di aplikasi, setara kode galat server.
String? geofenceProblem(OfficeArea area, GeofenceCheck check) =>
    switch (check.state) {
      GeofenceState.noFix => 'Lokasi belum terbaca. Coba kembali.',
      GeofenceState.stale => 'Lokasi sudah usang. Ambil lokasi kembali.',
      GeofenceState.mocked => 'Perangkat melaporkan indikasi lokasi palsu.',
      GeofenceState.waitingAccuracy =>
        'Menunggu GPS lebih akurat (±${check.accuracy!.ceil()} m, '
            'batas ±${area.maxAccuracyMeters.floor()} m). '
            'Tetap di area terbuka lalu coba lagi.',
      GeofenceState.outside =>
        'Di luar area presensi (${formatMeters(check.distance!)} m dari '
            'titik pusat, radius ${formatMeters(area.radiusMeters)} m).',
      GeofenceState.inside => null,
    };

/// Mendengarkan GPS sampai akurasinya memenuhi batas area, paling lama
/// [timeout]. Bila waktu habis, bacaan terakhir dikembalikan agar alasannya
/// bisa ditampilkan.
Future<DeviceFix> acquireFix(
  DeviceFixStream watch,
  OfficeArea area, {
  Duration timeout = const Duration(seconds: 20),
}) {
  final done = Completer<DeviceFix>();
  DeviceFix? last;
  late final StreamSubscription<DeviceFix> subscription;
  void finish() {
    if (done.isCompleted) return;
    subscription.cancel();
    if (last != null) {
      done.complete(last);
    } else {
      done.completeError(TimeoutException('Lokasi belum ditemukan.', timeout));
    }
  }

  final timer = Timer(timeout, finish);
  subscription = watch().listen(
    (fix) {
      last = fix;
      if (area.accurateEnough(fix)) finish();
    },
    onError: (Object error) {
      if (done.isCompleted) return;
      subscription.cancel();
      done.completeError(error);
    },
    onDone: finish,
  );
  return done.future.whenComplete(timer.cancel);
}

/// Pemeriksaan lengkap sebelum mengirim presensi; melempar [ServiceFailure]
/// dengan pesan yang sesuai bila belum memenuhi syarat.
void requireInsideArea(OfficeArea area, DeviceFix fix) {
  final problem = geofenceProblem(area, evaluateGeofence(area, fix));
  if (problem != null) throw ServiceFailure(problem);
}
