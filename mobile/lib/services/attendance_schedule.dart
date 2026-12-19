import 'package:intl/intl.dart';

import 'daily_tasks.dart';

abstract interface class AdminScheduleSource {
  Future<AttendanceSchedule> adminSchedule();
  Future<AttendanceSchedule> saveSchedule(AttendanceSchedule hours);
}

/// Jadwal WIB dari API. Nilai bawaan dipakai selama server lama masih aktif.
class AttendanceSchedule {
  const AttendanceSchedule({
    this.revision = 0,
    this.checkInOpens = '05.00',
    this.checkInDeadline = '07.30',
    this.checkOutOpens = '15.30',
    this.checkOutCloses = '18.00',
    this.clock = DateTime.now,
  });

  final int revision;
  final String checkInOpens;
  final String checkInDeadline;
  final String checkOutOpens;
  final String checkOutCloses;
  final DateTime Function() clock;

  factory AttendanceSchedule.fromResponse(
    Map<String, dynamic> response, {
    bool requireSchedule = false,
  }) {
    final hours = response['schedule'] ?? response['office'];
    final revision = hours is Map ? hours['revision'] : null;
    if (requireSchedule &&
        (response['schedule'] == null || revision is! int || revision < 0)) {
      throw const FormatException('Revisi jadwal tidak tersedia.');
    }
    String readTime(String field, String fallback) {
      final value = hours is Map ? hours[field] : null;
      final time = value is String ? value.replaceAll(':', '.') : '';
      if (validTaskTime(time)) return time;
      if (requireSchedule) throw const FormatException('Jam tidak valid.');
      return fallback;
    }

    const defaults = AttendanceSchedule();
    final timestamp = response['serverTime'];
    final server = timestamp is String ? DateTime.tryParse(timestamp) : null;
    // Setelah sinkronisasi, perubahan jam HP tidak menggeser jadwal presensi.
    final elapsed = server == null ? null : (Stopwatch()..start());
    return AttendanceSchedule(
      revision: revision is int ? revision : 0,
      checkInOpens: readTime('checkInOpens', defaults.checkInOpens),
      checkInDeadline: readTime('checkInDeadline', defaults.checkInDeadline),
      checkOutOpens: readTime('checkOutOpens', defaults.checkOutOpens),
      checkOutCloses: readTime('checkOutCloses', defaults.checkOutCloses),
      clock: server == null ? DateTime.now : () => server.add(elapsed!.elapsed),
    );
  }

  Map<String, dynamic> toJson() => {
    'revision': revision,
    'checkInOpens': checkInOpens.replaceAll('.', ':'),
    'checkInDeadline': checkInDeadline.replaceAll('.', ':'),
    'checkOutOpens': checkOutOpens.replaceAll('.', ':'),
    'checkOutCloses': checkOutCloses.replaceAll('.', ':'),
  };

  String? get validationError {
    if (checkInOpens.compareTo(checkInDeadline) >= 0) {
      return 'Jam mulai masuk harus lebih awal dari batas tepat waktu.';
    }
    if (checkInDeadline.compareTo(checkOutOpens) >= 0) {
      return 'Jam mulai pulang harus setelah batas tepat waktu.';
    }
    if (checkOutOpens.compareTo(checkOutCloses) >= 0) {
      return 'Batas pulang harus setelah jam mulai pulang pada hari yang sama.';
    }
    return null;
  }

  String get lastCheckIn {
    final minutes =
        int.parse(checkOutOpens.substring(0, 2)) * 60 +
        int.parse(checkOutOpens.substring(3)) -
        1;
    return '${(minutes ~/ 60).toString().padLeft(2, '0')}.${(minutes % 60).toString().padLeft(2, '0')}';
  }

  String deadlineFor(Map<String, dynamic> record) {
    final value = record['checkInDeadline'];
    final time = value is String ? value.replaceAll(':', '.') : '';
    return validTaskTime(time) ? time : checkInDeadline;
  }

  DateTime nowWib([DateTime? instant]) =>
      (instant ?? clock()).toUtc().add(const Duration(hours: 7));

  /// Menit pembukaan pulang sekaligus menutup presensi masuk.
  String? blockedReason(DateTime wib, {required bool checkingOut}) {
    final time = DateFormat('HH.mm').format(wib);
    if (checkingOut) {
      if (time.compareTo(checkOutOpens) < 0) {
        return 'Presensi pulang dibuka pukul $checkOutOpens WIB.';
      }
      if (time.compareTo(checkOutCloses) > 0) {
        return 'Batas presensi pulang pukul $checkOutCloses WIB sudah lewat.';
      }
    } else {
      if (time.compareTo(checkInOpens) < 0) {
        return 'Presensi masuk dibuka pukul $checkInOpens WIB.';
      }
      if (time.compareTo(checkOutOpens) >= 0) {
        return 'Presensi masuk sudah ditutup sejak pukul $checkOutOpens WIB.';
      }
    }
    return null;
  }
}
