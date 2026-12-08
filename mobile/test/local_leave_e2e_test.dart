import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:si_melayur/models/leave.dart';
import 'package:si_melayur/services/laravel_gateway.dart';

/// Uji end-to-end izin/sakit terhadap Laravel LOKAL (bukan produksi):
///
///   flutter test test/local_leave_e2e_test.dart \
///     --dart-define=LOCAL_E2E_URL=http://127.0.0.1:8010/api/mobile \
///     --dart-define=LOCAL_E2E_SECRETS=BERKAS_JSON_SEEDER_LOKAL
///
/// Tanpa kedua nilai itu, tes dilewati.
const _url = String.fromEnvironment('LOCAL_E2E_URL');
const _secrets = String.fromEnvironment('LOCAL_E2E_SECRETS');

// PNG 1x1 yang sah, agar server memeriksa isi berkas sungguhan.
final _png = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  ),
);

void main() {
  final skip = _url.isEmpty || _secrets.isEmpty
      ? 'Butuh LOCAL_E2E_URL dan LOCAL_E2E_SECRETS'
      : null;

  test('Izin/sakit end-to-end: peserta kirim, admin lihat & unduh', () async {
    final endpoint = Uri.parse(_url);
    expect(
      {'127.0.0.1', 'localhost'}.contains(endpoint.host),
      isTrue,
      reason: 'Uji ini hanya untuk server lokal.',
    );
    final secrets =
        jsonDecode(File(_secrets).readAsStringSync()) as Map<String, dynamic>;
    final wib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final today = DateTime(wib.year, wib.month, wib.day);
    final tomorrow = DateTime(wib.year, wib.month, wib.day + 1);

    final participant = LaravelGateway(endpoint: endpoint)
      ..useSessionForTesting(secrets['participantToken'] as String);

    // Sakit tanpa bukti ditolak server.
    await expectLater(
      participant.submitLeave(
        LeaveDraft(
          type: LeaveType.sick,
          startDate: today,
          endDate: today,
          reason: 'Demam',
        ),
      ),
      throwsA(isA<ServiceFailure>()),
    );

    final sick = await participant.submitLeave(
      LeaveDraft(
        type: LeaveType.sick,
        startDate: today,
        endDate: today,
        reason: 'Demam',
        note: 'Istirahat di rumah.',
        attachment: _png,
        attachmentName: 'surat-dokter.png',
      ),
    );
    expect(sick.type, LeaveType.sick);
    expect(sick.attachmentMime, 'image/png');
    expect(sick.seen, isFalse);

    // Tanggal yang sama tidak boleh diajukan dua kali.
    await expectLater(
      participant.submitLeave(
        LeaveDraft(
          type: LeaveType.permit,
          startDate: today,
          endDate: today,
          reason: 'Urusan kampus',
        ),
      ),
      throwsA(
        isA<ServiceFailure>().having(
          (failure) => failure.message,
          'message',
          isNotEmpty,
        ),
      ),
    );

    final permit = await participant.submitLeave(
      LeaveDraft(
        type: LeaveType.permit,
        startDate: tomorrow,
        endDate: tomorrow,
        reason: 'Urusan kampus',
      ),
    );
    expect(permit.hasAttachment, isFalse);

    final history = await participant.loadAttendance();
    expect(LeaveRequest.listFrom(history['leaves']).map((l) => l.id), [
      permit.id,
      sick.id,
    ]);

    // Admin: masuk dengan kata sandi uji, lihat daftar, lampiran, unduh.
    final admin = LaravelGateway(endpoint: endpoint);
    await admin.loginWithPassword(
      secrets['adminEmail'] as String,
      secrets['adminPassword'] as String,
    );
    final day = await admin.adminLeave(today);
    final listed = day.requests.singleWhere((leave) => leave.id == sick.id);
    expect(listed.name, 'Tazkiyah Uji');
    expect(day.sick, 1);

    final roster = await admin.adminRoster(today);
    expect(roster.permissionsTracked, isTrue);
    expect(roster.summary.permission, 1);

    final attachment = await admin.leaveAttachment(sick.id);
    expect(attachment.mime, 'image/png');
    expect(attachment.bytes, _png);

    final link = await admin.leaveDownloadLink(sick.id);
    final download = await http.get(link);
    expect(download.statusCode, 200);
    expect(download.bodyBytes, _png);
    expect(
      download.headers['content-disposition'],
      contains('bukti-sakit-${leaveApiDate(today)}.png'),
    );
    // Tautan tanpa tanda tangan ditolak.
    final unsigned = link.replace(query: '');
    expect((await http.get(unsigned)).statusCode, 403);

    expect((await admin.markLeaveSeen(sick.id)).seen, isTrue);
    final mine = await participant.loadLeave();
    expect(mine.singleWhere((leave) => leave.id == sick.id).seen, isTrue);

    // Detail peserta di admin memuat kedua catatan izin/sakit.
    final row = roster.participants.singleWhere(
      (row) => row.name == 'Tazkiyah Uji',
    );
    final detail = await admin.adminDetail(row.id, today);
    expect(detail.permissionsTracked, isTrue);
    expect(LeaveRequest.listFrom(detail.permissions), hasLength(2));

    // Peserta tidak boleh membuka endpoint admin.
    await expectLater(
      participant.adminLeave(today),
      throwsA(isA<ServiceFailure>()),
    );
    participant.close();
    admin.close();
  }, skip: skip);
}
