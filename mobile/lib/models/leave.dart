import 'dart:typed_data';

import 'package:intl/intl.dart';

const leaveAdvanceDays = 30;

/// Jenis ketidakhadiran yang dicatat peserta.
enum LeaveType {
  sick('sick', 'Sakit'),
  permit('permit', 'Izin');

  const LeaveType(this.api, this.label);

  final String api;
  final String label;

  static LeaveType? parse(Object? value) =>
      values.where((type) => type.api == value).firstOrNull;
}

DateTime? _day(Object? value) {
  if (value is! String) return null;
  final date = DateTime.tryParse(value);
  return date == null ? null : DateTime(date.year, date.month, date.day);
}

String leaveApiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

/// Pengajuan izin/sakit dari server. Izin/sakit hanya dicatat: tidak ada
/// persetujuan, admin cukup menandai "dilihat".
class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.type,
    required this.startDate,
    required this.endDate,
    this.name = '',
    this.reason = '',
    this.note = '',
    this.attachmentMime,
    this.attachmentSize = 0,
    this.seen = false,
  });

  /// Null bila data dari server tidak lengkap; baris seperti itu dilewati.
  static LeaveRequest? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final type = LeaveType.parse(json['type']);
    final start = _day(json['startDate']);
    final end = _day(json['endDate']) ?? start;
    if (id is! String || id.isEmpty || type == null || start == null) {
      return null;
    }
    final attachment = json['attachment'];
    final size = attachment is Map ? attachment['size'] : null;
    String text(Object? value) => value is String ? value.trim() : '';
    return LeaveRequest(
      id: id,
      type: type,
      startDate: start,
      endDate: end!.isBefore(start) ? start : end,
      name: text(json['name']),
      reason: text(json['reason']),
      note: text(json['note']),
      attachmentMime: attachment is Map && attachment['mime'] is String
          ? attachment['mime'] as String
          : null,
      attachmentSize: size is int ? size : 0,
      seen: json['seen'] == true,
    );
  }

  static List<LeaveRequest> listFrom(Object? value) => value is List
      ? value.map(tryParse).whereType<LeaveRequest>().toList()
      : const [];

  final String id;
  final LeaveType type;
  final DateTime startDate;
  final DateTime endDate;
  final String name;
  final String reason;
  final String note;
  final String? attachmentMime;
  final int attachmentSize;
  final bool seen;

  bool get hasAttachment => attachmentMime != null;
  bool get attachmentIsImage => attachmentMime?.startsWith('image/') == true;
  int get days => endDate.difference(startDate).inDays + 1;

  bool covers(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    return !date.isBefore(startDate) && !date.isAfter(endDate);
  }

  /// Keterangan singkat: alasan dan catatan, tanpa pengulangan.
  String get summary {
    if (reason.isEmpty) return note;
    if (note.isEmpty || note == reason) return reason;
    return '$reason · $note';
  }

  String get attachmentLabel => !hasAttachment
      ? 'Tanpa lampiran'
      : attachmentIsImage
      ? '1 foto'
      : '1 PDF';

  LeaveRequest markedSeen() => LeaveRequest(
    id: id,
    type: type,
    startDate: startDate,
    endDate: endDate,
    name: name,
    reason: reason,
    note: note,
    attachmentMime: attachmentMime,
    attachmentSize: attachmentSize,
    seen: true,
  );
}

/// Isian formulir izin/sakit sebelum dikirim.
class LeaveDraft {
  const LeaveDraft({
    required this.type,
    required this.startDate,
    required this.endDate,
    this.reason = '',
    this.note = '',
    this.attachment,
    this.attachmentName,
  });

  final LeaveType type;
  final DateTime startDate;
  final DateTime endDate;
  final String reason;
  final String note;
  final Uint8List? attachment;
  final String? attachmentName;
}

/// Ringkasan izin/sakit per tanggal untuk layar admin.
class LeaveDay {
  LeaveDay({required this.date, required this.requests});

  factory LeaveDay.fromJson(Map<String, dynamic> json) => LeaveDay(
    date: _day(json['date']) ?? DateTime.now(),
    requests: LeaveRequest.listFrom(json['requests']),
  );

  final DateTime date;
  final List<LeaveRequest> requests;

  int get sick => requests.where((r) => r.type == LeaveType.sick).length;
  int get permit => requests.where((r) => r.type == LeaveType.permit).length;
}

/// Lampiran yang dimuat untuk pratinjau admin.
class LeaveAttachment {
  const LeaveAttachment({required this.bytes, required this.mime});

  final Uint8List bytes;
  final String mime;

  bool get isImage => mime.startsWith('image/');
}

/// Sumber data izin/sakit untuk layar admin; diisi LaravelGateway.
abstract interface class LeaveAdminSource {
  Future<LeaveDay> adminLeave(DateTime date);

  Future<LeaveRequest> markLeaveSeen(String id);

  Future<LeaveAttachment> leaveAttachment(String id);

  Future<Uri> leaveDownloadLink(String id);
}
