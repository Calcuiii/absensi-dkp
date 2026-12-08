import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

typedef OfficeAddressMatch = ({String label, LatLng point});

const _channel = MethodChannel('si_melayur/office_address');

Future<List<OfficeAddressMatch>> searchOfficeAddress(String address) async {
  final rows = await _channel
      .invokeListMethod<Map<Object?, Object?>>('search', address)
      .timeout(const Duration(seconds: 15));
  final matches = <OfficeAddressMatch>[];
  final seen = <LatLng>{};
  for (final row in rows ?? const []) {
    final latitude = row['latitude'];
    final longitude = row['longitude'];
    if (latitude is! num ||
        longitude is! num ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      continue;
    }
    final point = LatLng(latitude.toDouble(), longitude.toDouble());
    if (!seen.add(point)) continue;

    final label = row['label'];
    matches.add((
      label: label is String && label.trim().isNotEmpty
          ? label.trim()
          : address,
      point: point,
    ));
  }
  return matches;
}
