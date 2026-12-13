import 'dart:convert';

import 'package:intl/intl.dart';

import '../models/leave.dart';
import '../models/models.dart';
import 'daily_tasks.dart';

/// Jam pengingat presensi pulang (WIB). Belum ada jam pulang resmi dari
/// server, jadi diseragamkan di sini.
const checkOutReminderTime = '16.00';

/// Batas masuk bawaan bila server tidak mengirim `checkInDeadline`.
const defaultCheckInDeadline = '07.30';

/// Berapa hari ke depan pengingat dijadwalkan sekaligus. Dijadwal ulang
/// setiap aplikasi dibuka, setelah presensi, dan setelah pengaturan berubah.
const reminderPlanDays = 7;

const _wib = Duration(hours: 7);

enum ReminderKind {
  /// X menit sebelum batas masuk.
  checkIn,

  /// Satu menit setelah batas masuk, bila belum presensi.
  missed,

  /// Jam pulang, bila sudah masuk dan belum pulang.
  checkOut,

  /// Catatan di daftar notifikasi: presensi masuk tercatat.
  recordedIn,

  /// Catatan di daftar notifikasi: presensi pulang tercatat.
  recordedOut,
}

/// Pilihan pengguna untuk pengingat; disimpan di HP.
class ReminderSettings {
  const ReminderSettings({
    this.checkIn = true,
    this.leadMinutes = 15,
    this.missed = true,
    this.checkOut = true,
    this.asked = false,
  });

  static const leadChoices = [15, 30, 5];
  static const storageKey = 'notif.settings.v1';

  final bool checkIn;
  final int leadMinutes;
  final bool missed;
  final bool checkOut;

  /// Lembar ajakan "Aktifkan pengingat presensi?" sudah pernah dijawab.
  final bool asked;

  bool get anyOn => checkIn || missed || checkOut;

  ReminderSettings copyWith({
    bool? checkIn,
    int? leadMinutes,
    bool? missed,
    bool? checkOut,
    bool? asked,
  }) => ReminderSettings(
    checkIn: checkIn ?? this.checkIn,
    leadMinutes: leadMinutes ?? this.leadMinutes,
    missed: missed ?? this.missed,
    checkOut: checkOut ?? this.checkOut,
    asked: asked ?? this.asked,
  );

  String encode() => jsonEncode({
    'checkIn': checkIn,
    'leadMinutes': leadMinutes,
    'missed': missed,
    'checkOut': checkOut,
    'asked': asked,
  });

  static ReminderSettings decode(String? raw) {
    if (raw == null) return const ReminderSettings();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const ReminderSettings();
      final lead = json['leadMinutes'];
      bool flag(String key, bool fallback) =>
          json[key] is bool ? json[key] as bool : fallback;
      return ReminderSettings(
        checkIn: flag('checkIn', true),
        leadMinutes: lead is int && leadChoices.contains(lead) ? lead : 15,
        missed: flag('missed', true),
        checkOut: flag('checkOut', true),
        asked: flag('asked', false),
      );
    } catch (_) {
      return const ReminderSettings();
    }
  }
}

/// Data peserta yang menentukan kapan pengingat perlu dikirim.
class ReminderContext {
  const ReminderContext({
    this.records = const [],
    this.leaves = const [],
    this.deadline = defaultCheckInDeadline,
    this.periodStart,
    this.periodEnd,
  });

  /// Dari respons login (`startDate`/`endDate`) dan data kantor
  /// (`checkInDeadline`).
  factory ReminderContext.from({
    required Map<String, dynamic> access,
    Map<String, dynamic>? office,
    List<Map<String, dynamic>> records = const [],
    List<LeaveRequest> leaves = const [],
  }) => ReminderContext(
    records: records,
    leaves: leaves,
    deadline: normalizeDeadline(office?['checkInDeadline']),
    periodStart: _date(access['startDate']),
    periodEnd: _date(access['endDate']),
  );

  final List<Map<String, dynamic>> records;
  final List<LeaveRequest> leaves;

  /// Batas masuk WIB dengan format `HH.mm`.
  final String deadline;
  final DateTime? periodStart, periodEnd;

  Map<String, dynamic> recordOn(String day) =>
      records.where((r) => r['date'] == day).firstOrNull ?? const {};
}

DateTime? _date(Object? value) {
  if (value is! String) return null;
  final date = DateTime.tryParse(value.trim());
  return date == null ? null : DateTime(date.year, date.month, date.day);
}

String normalizeDeadline(Object? value) {
  if (value is! String) return defaultCheckInDeadline;
  final text = value.trim().replaceAll(':', '.');
  return validTaskTime(text) ? text : defaultCheckInDeadline;
}

int _minutes(String hhmm) {
  final parts = hhmm.split('.');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

String _hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}.'
    '${(minutes % 60).toString().padLeft(2, '0')}';

/// Satu pengingat atau catatan. [at] adalah waktu mutlak (UTC); [time]
/// adalah jamnya di WIB untuk ditampilkan.
class AttendanceReminder {
  const AttendanceReminder({
    required this.kind,
    required this.day,
    required this.time,
    required this.title,
    required this.body,
    this.late = false,
  });

  final ReminderKind kind;

  /// Tanggal WIB, `yyyy-MM-dd`.
  final String day;
  final String time;
  final String title, body;
  final bool late;

  DateTime get at {
    final d = DateTime.parse(day);
    final m = _minutes(time);
    return DateTime.utc(d.year, d.month, d.day, m ~/ 60, m % 60).subtract(_wib);
  }

  /// Id notifikasi Android: unik per hari dan jenis, muat di int32.
  int get id =>
      int.parse(day.substring(2).replaceAll('-', '')) * 10 + kind.index;

  @override
  String toString() => '$day $time ${kind.name}';
}

DateTime _wibDay(DateTime now) {
  final w = now.toUtc().add(_wib);
  return DateTime(w.year, w.month, w.day);
}

String _wibTime(DateTime now) =>
    DateFormat('HH.mm').format(now.toUtc().add(_wib));

/// Hari kerja yang boleh mendapat pengingat: Senin–Jumat, di dalam periode
/// magang, dan bukan hari izin/sakit. Hari libur nasional belum ada datanya.
bool reminderDay(DateTime day, ReminderContext context) {
  if (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
    return false;
  }
  final start = context.periodStart, end = context.periodEnd;
  if (start != null && day.isBefore(start)) return false;
  if (end != null && day.isAfter(end)) return false;
  return !context.leaves.any((leave) => leave.covers(day));
}

/// Pengingat yang mungkin dikirim pada [day] sesuai pengaturan, belum
/// memperhitungkan presensi hari itu.
List<AttendanceReminder> _candidates(
  DateTime day,
  ReminderSettings settings,
  ReminderContext context,
) {
  if (!reminderDay(day, context)) return const [];
  final date = DateFormat('yyyy-MM-dd').format(day);
  final deadline = _minutes(context.deadline);
  final label = context.deadline;
  return [
    if (settings.checkIn && deadline - settings.leadMinutes >= 0)
      AttendanceReminder(
        kind: ReminderKind.checkIn,
        day: date,
        time: _hhmm(deadline - settings.leadMinutes),
        title: 'Jangan lupa presensi masuk',
        body:
            'Batas masuk $label, tinggal ${settings.leadMinutes} menit lagi. '
            'Pastikan sudah di area kantor.',
      ),
    if (settings.missed && deadline + 1 < 24 * 60)
      AttendanceReminder(
        kind: ReminderKind.missed,
        day: date,
        time: _hhmm(deadline + 1),
        title: 'Kamu belum presensi masuk',
        body: 'Batas $label sudah lewat. Presensi sekarang tetap tercatat.',
        late: true,
      ),
    if (settings.checkOut)
      AttendanceReminder(
        kind: ReminderKind.checkOut,
        day: date,
        time: checkOutReminderTime,
        title: 'Waktunya presensi pulang',
        body: 'Geser tombol Presensi Pulang sebelum meninggalkan kantor.',
      ),
  ];
}

/// Pengingat yang dijadwalkan di HP mulai [now], untuk [days] hari.
///
/// - Masuk dan "belum masuk" dilewati pada hari yang sudah presensi masuk.
/// - Pulang hanya untuk hari ini, setelah presensi masuk dan sebelum
///   presensi pulang. Presensi masuk selalu lewat aplikasi, jadi jadwal
///   pulang dibuat saat itu juga.
List<AttendanceReminder> planReminders({
  required DateTime now,
  required ReminderSettings settings,
  required ReminderContext context,
  int days = reminderPlanDays,
}) {
  final today = _wibDay(now);
  final result = <AttendanceReminder>[];
  for (var offset = 0; offset < days; offset++) {
    final day = DateTime(today.year, today.month, today.day + offset);
    final record = context.recordOn(DateFormat('yyyy-MM-dd').format(day));
    final checkedIn = attendanceTime(record['checkIn']) != null;
    final checkedOut = attendanceTime(record['checkOut']) != null;
    for (final reminder in _candidates(day, settings, context)) {
      if (!reminder.at.isAfter(now)) continue;
      final keep = switch (reminder.kind) {
        ReminderKind.checkIn || ReminderKind.missed => !checkedIn,
        ReminderKind.checkOut => offset == 0 && checkedIn && !checkedOut,
        _ => false,
      };
      if (keep) result.add(reminder);
    }
  }
  return result;
}

/// Isi daftar notifikasi (lonceng) untuk hari ini dan kemarin: pengingat
/// yang sudah jatuh tempo dan presensi yang tercatat, terbaru lebih dulu.
List<AttendanceReminder> inboxItems({
  required DateTime now,
  required ReminderSettings settings,
  required ReminderContext context,
}) {
  final today = _wibDay(now);
  final nowTime = _wibTime(now);
  final result = <AttendanceReminder>[];
  for (final offset in const [0, 1]) {
    final day = DateTime(today.year, today.month, today.day - offset);
    final date = DateFormat('yyyy-MM-dd').format(day);
    final record = context.recordOn(date);
    final checkIn = attendanceTime(record['checkIn']);
    final checkOut = attendanceTime(record['checkOut']);
    bool past(String time) => offset > 0 || time.compareTo(nowTime) <= 0;
    // Pengingat dianggap terkirim bila presensinya belum ada saat jamnya.
    bool before(String? time, String at) =>
        time != null && time.compareTo(at) <= 0;
    for (final reminder in _candidates(day, settings, context)) {
      if (!past(reminder.time)) continue;
      final sent = switch (reminder.kind) {
        ReminderKind.checkIn ||
        ReminderKind.missed => !before(checkIn, reminder.time),
        ReminderKind.checkOut =>
          before(checkIn, reminder.time) && !before(checkOut, reminder.time),
        _ => false,
      };
      if (sent) result.add(reminder);
    }
    if (checkIn != null) {
      final late = isLateCheckIn(checkIn, context.deadline);
      result.add(
        AttendanceReminder(
          kind: ReminderKind.recordedIn,
          day: date,
          time: checkIn,
          title: 'Presensi masuk tercatat',
          body: late
              ? 'Masuk $checkIn, lewat dari batas ${context.deadline}.'
              : 'Masuk $checkIn, sebelum batas ${context.deadline}.',
          late: late,
        ),
      );
    }
    if (checkOut != null) {
      result.add(
        AttendanceReminder(
          kind: ReminderKind.recordedOut,
          day: date,
          time: checkOut,
          title: 'Presensi pulang tercatat',
          body: 'Pulang $checkOut. Terima kasih untuk hari ini.',
        ),
      );
    }
  }
  result.sort((a, b) => b.at.compareTo(a.at));
  return result;
}
