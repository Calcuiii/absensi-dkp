import 'package:latlong2/latlong.dart';

import '../services/geofence.dart';

/// Nama bawaan area presensi; sama dengan server.
const defaultOfficeName = 'Kantor Pusat DKP Provinsi Jawa Timur';

/// Batas radius yang boleh diisi admin; server memeriksa ulang.
const minOfficeRadius = 1;
const maxOfficeRadius = 100;

/// Panjang alamat maksimum; sama dengan kolom server.
const maxOfficeAddressLength = 255;

/// Asal area presensi yang sedang dipakai peserta.
enum OfficeSource {
  /// Area diaktifkan admin dari aplikasi.
  database,

  /// Belum ada area dari aplikasi; server memakai `.env`.
  env,

  /// Belum ada area yang valid.
  none;

  static OfficeSource parse(Object? value) => switch (value) {
    'database' => database,
    'env' => env,
    _ => none,
  };
}

/// Area presensi yang berlaku untuk peserta, dari `GET /admin/office`.
class AdminOffice {
  const AdminOffice({
    required this.source,
    this.area,
    this.name = defaultOfficeName,
    this.address,
    this.activatedAt,
    this.activatedBy,
    this.minRadius = minOfficeRadius,
    this.maxRadius = maxOfficeRadius,
  });

  final OfficeSource source;

  /// Titik, radius, dan batas akurasi; null bila belum ada area yang valid.
  final OfficeArea? area;
  final String name;
  final String? address;
  final DateTime? activatedAt;
  final String? activatedBy;
  final int minRadius;
  final int maxRadius;

  LatLng? get center => area?.center;

  /// Radius dalam meter bulat seperti yang diisi admin.
  int? get radius => area?.radiusMeters.round();

  factory AdminOffice.fromJson(Map<String, dynamic> json) {
    final office = json['office'];
    final officeMap = office is Map<String, dynamic> ? office : null;
    final limits = json['radiusLimits'];
    int limit(String key, int fallback) => limits is Map && limits[key] is num
        ? (limits[key] as num).round()
        : fallback;
    final name = officeMap?['name'];
    final address = officeMap?['address'];
    final activatedAt = json['activatedAt'];
    final activatedBy = json['activatedBy'];
    return AdminOffice(
      source: OfficeSource.parse(json['source']),
      area: OfficeArea.fromJson(officeMap),
      name: name is String && name.trim().isNotEmpty ? name : defaultOfficeName,
      address: address is String && address.trim().isNotEmpty ? address : null,
      activatedAt: activatedAt is String
          ? DateTime.tryParse(activatedAt)
          : null,
      activatedBy: activatedBy is String && activatedBy.isNotEmpty
          ? activatedBy
          : null,
      minRadius: limit('min', minOfficeRadius),
      maxRadius: limit('max', maxOfficeRadius),
    );
  }
}

/// Area baru yang akan diaktifkan dari layar Tinjau Perubahan.
class OfficeAreaDraft {
  const OfficeAreaDraft({
    required this.address,
    required this.point,
    required this.radius,
  });

  final String address;
  final LatLng point;
  final int radius;

  Map<String, dynamic> toJson() => {
    'address': address.trim(),
    'latitude': double.parse(point.latitude.toStringAsFixed(7)),
    'longitude': double.parse(point.longitude.toStringAsFixed(7)),
    'radiusMeters': radius,
  };
}

/// Pesan galat untuk isian radius; null berarti valid.
String? radiusError(
  String text, {
  int min = minOfficeRadius,
  int max = maxOfficeRadius,
}) {
  final value = int.tryParse(text.trim());
  if (value == null || value < min || value > max) {
    return 'Isi angka $min sampai $max.';
  }
  return null;
}

/// Koordinat untuk dibaca admin, 7 desimal seperti yang disimpan server.
String formatCoordinate(LatLng point) =>
    '${point.latitude.toStringAsFixed(7)}, '
    '${point.longitude.toStringAsFixed(7)}';

/// Sumber data layar Area Presensi; diganti sumber palsu di tes.
abstract interface class AdminOfficeSource {
  Future<AdminOffice> adminOffice();

  /// Mengaktifkan [draft] sebagai satu-satunya area presensi.
  Future<AdminOffice> activateAdminOffice(OfficeAreaDraft draft);
}
