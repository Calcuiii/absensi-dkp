import 'package:intl/intl.dart';

import '../services/laravel_gateway.dart' show ServiceFailure;

/// Status presensi yang dihitung server untuk layar PJ/admin.
enum AdminStatus { onTime, late, permission, notCheckedIn }

AdminStatus _status(Object? value) => switch (value) {
  'onTime' => AdminStatus.onTime,
  'late' => AdminStatus.late,
  'permission' => AdminStatus.permission,
  'notCheckedIn' => AdminStatus.notCheckedIn,
  _ => throw const ServiceFailure('Status presensi dari server tidak dikenal.'),
};

/// Jam lokal WIB (HH.mm) dari stempel waktu ISO server.
String? _clock(Object? sample) {
  if (sample is! Map || sample['at'] is! String) return null;
  final stamp = DateTime.tryParse(sample['at'] as String);
  if (stamp == null) return null;
  return DateFormat('HH.mm')
      .format(stamp.toUtc().add(const Duration(hours: 7)));
}

String _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : '';

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

String apiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

class AdminLocation {
  const AdminLocation({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.distanceMeters,
  });

  final double latitude;
  final double longitude;
  final double? accuracy;
  final double? distanceMeters;

  static AdminLocation? fromSample(Object? sample) {
    if (sample is! Map) return null;
    final lat = sample['latitude'];
    final lng = sample['longitude'];
    if (lat is! num || lng is! num) return null;
    final accuracy = sample['accuracy'];
    final distance = sample['distanceMeters'];
    return AdminLocation(
      latitude: lat.toDouble(),
      longitude: lng.toDouble(),
      accuracy: accuracy is num ? accuracy.toDouble() : null,
      distanceMeters: distance is num ? distance.toDouble() : null,
    );
  }
}

class AdminParticipantRow {
  AdminParticipantRow.fromJson(Map<String, dynamic> json)
    : id = _text(json['id']),
      name = _text(json['name']).isEmpty ? 'Peserta' : _text(json['name']),
      email = _text(json['email']),
      institution = _text(json['institution']),
      activity = _text(json['activity']),
      startDate = _date(json['startDate']),
      endDate = _date(json['endDate']),
      checkIn = _clock(json['checkIn']),
      checkOut = _clock(json['checkOut']),
      checkInLocation = AdminLocation.fromSample(json['checkIn']),
      checkOutLocation = AdminLocation.fromSample(json['checkOut']),
      status = _status(json['status']) {
    if (id.isEmpty) {
      throw const ServiceFailure('Data peserta dari server tidak valid.');
    }
  }

  final String id;
  final String name;
  final String email;
  final String institution;
  final String activity;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? checkIn;
  final String? checkOut;
  final AdminLocation? checkInLocation;
  final AdminLocation? checkOutLocation;
  final AdminStatus status;

  /// "Kegiatan • Institusi" tanpa bagian yang kosong.
  String get subtitle =>
      [activity, institution].where((part) => part.isNotEmpty).join(' • ');
}

class AdminSummary {
  AdminSummary.fromJson(Map<String, dynamic> json)
    : total = _int(json['total']),
      checkedIn = _int(json['checkedIn']),
      onTime = _int(json['onTime']),
      late = _int(json['late']),
      notCheckedIn = _int(json['notCheckedIn']),
      permission = _int(json['permission']);

  final int total;
  final int checkedIn;
  final int onTime;
  final int late;
  final int notCheckedIn;
  final int permission;

  static int _int(Object? value) => value is int && value >= 0 ? value : 0;
}

class AdminRoster {
  AdminRoster({
    required this.date,
    required this.deadline,
    required this.summary,
    required this.participants,
    required this.permissionsTracked,
  });

  factory AdminRoster.fromJson(Map<String, dynamic> json) {
    final date = _date(json['date']);
    final summary = json['summary'];
    final rows = json['participants'];
    if (date == null ||
        summary is! Map<String, dynamic> ||
        rows is! List ||
        rows.any((row) => row is! Map<String, dynamic>)) {
      throw const ServiceFailure('Data monitoring dari server tidak valid.');
    }
    return AdminRoster(
      date: date,
      deadline: _text(json['checkInDeadline']),
      summary: AdminSummary.fromJson(summary),
      participants: rows
          .cast<Map<String, dynamic>>()
          .map(AdminParticipantRow.fromJson)
          .toList(),
      permissionsTracked: json['permissionsTracked'] == true,
    );
  }

  final DateTime date;
  final String deadline;
  final AdminSummary summary;
  final List<AdminParticipantRow> participants;
  final bool permissionsTracked;
}

enum PeriodStatus { ongoing, upcoming, ended, completed, unknown }

class AdminParticipantDetail {
  AdminParticipantDetail({
    required this.date,
    required this.participant,
    required this.periodStatus,
    required this.placement,
    required this.supervisor,
    required this.permissions,
    required this.permissionsTracked,
  });

  factory AdminParticipantDetail.fromJson(Map<String, dynamic> json) {
    final date = _date(json['date']);
    final row = json['participant'];
    final permissions = json['permissions'];
    if (date == null || row is! Map<String, dynamic> || permissions is! List) {
      throw const ServiceFailure('Detail peserta dari server tidak valid.');
    }
    return AdminParticipantDetail(
      date: date,
      participant: AdminParticipantRow.fromJson(row),
      periodStatus: switch (row['periodStatus']) {
        'ongoing' => PeriodStatus.ongoing,
        'upcoming' => PeriodStatus.upcoming,
        'ended' => PeriodStatus.ended,
        'completed' => PeriodStatus.completed,
        _ => PeriodStatus.unknown,
      },
      placement: _text(json['placement']),
      supervisor: _text(json['supervisor']),
      permissions: permissions.whereType<Map<String, dynamic>>().toList(),
      permissionsTracked: json['permissionsTracked'] == true,
    );
  }

  final DateTime date;
  final AdminParticipantRow participant;
  final PeriodStatus periodStatus;
  final String placement;
  final String supervisor;
  final List<Map<String, dynamic>> permissions;
  final bool permissionsTracked;
}

/// Sumber data layar PJ/admin. Diisi [LaravelGateway] di aplikasi.
abstract interface class AdminDataSource {
  Future<AdminRoster> adminRoster(DateTime? date);

  Future<AdminParticipantDetail> adminDetail(String id, DateTime date);

  Future<Uri> adminExportLink(DateTime date);
}
