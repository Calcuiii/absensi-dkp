import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:si_melayur/models/leave.dart';
import 'package:si_melayur/screens/admin/leave_admin.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/screens/participant/leave_form_screen.dart';
import 'package:si_melayur/services/laravel_gateway.dart';
import 'package:si_melayur/theme/app_theme.dart';
import 'package:si_melayur/widgets/glass_widgets.dart';

// Semua data di sini contoh untuk pengujian, bukan data peserta sungguhan.

http.Response _json(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, dynamic> _leaveJson({
  String id = '7',
  String type = 'sick',
  String start = '2026-12-05',
  String? end,
  String? name,
  bool seen = false,
  String? mime = 'image/jpeg',
}) => {
  'id': id,
  'applicationId': '3',
  'name': ?name,
  'type': type,
  'startDate': start,
  'endDate': end ?? start,
  'days': 1,
  'reason': 'Demam',
  'note': 'Istirahat di rumah',
  'attachment': mime == null ? null : {'mime': mime, 'size': 3},
  'seen': seen,
  'submittedAt': '2026-12-04T23:40:00Z',
};

Future<LaravelGateway> _signedIn(
  Future<http.Response> Function(http.Request request) handler,
) async {
  final gateway = LaravelGateway(
    endpoint: Uri.parse('https://office.test/api/mobile'),
    client: MockClient((request) async {
      if (request.url.path.endsWith('/login/admin')) {
        return _json({
          'token': 'sesi-uji',
          'access': {'role': 'participant', 'name': 'Peserta Uji'},
        });
      }
      return handler(request);
    }),
  );
  await gateway.loginWithPassword('peserta@example.test', 'contoh-uji');
  return gateway;
}

class _FakeLeaveSource implements LeaveAdminSource {
  int seenCalls = 0;
  final links = <String>[];

  @override
  Future<LeaveDay> adminLeave(DateTime date) async => LeaveDay(
    date: date,
    requests: [
      LeaveRequest.tryParse(
        _leaveJson(name: 'Tazkiyah Arrosyidah', mime: 'application/pdf'),
      )!,
    ],
  );

  @override
  Future<LeaveRequest> markLeaveSeen(String id) async {
    seenCalls++;
    return LeaveRequest.tryParse(_leaveJson(id: id, seen: true))!;
  }

  @override
  Future<LeaveAttachment> leaveAttachment(String id) async => LeaveAttachment(
    bytes: Uint8List.fromList(utf8.encode('%PDF-1.4')),
    mime: 'application/pdf',
  );

  @override
  Future<Uri> leaveDownloadLink(String id) async {
    links.add(id);
    return Uri.parse('https://office.test/api/mobile/admin/leave/$id/download');
  }
}

/// Font tes lebih lebar dari font asli: gulir dulu agar target terlihat.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void _phone(WidgetTester tester, [Size size = const Size(390, 844)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  test('Leave is sent as multipart and the 201 reply is read', () async {
    late http.Request sent;
    final gateway = await _signedIn((request) async {
      sent = request;
      return _json(_leaveJson(), 201);
    });
    final leave = await gateway.submitLeave(
      LeaveDraft(
        type: LeaveType.sick,
        startDate: DateTime(2026, 12, 5),
        endDate: DateTime(2026, 12, 5),
        reason: 'Demam',
        note: '  Istirahat di rumah ',
        attachment: Uint8List.fromList([1, 2, 3]),
        attachmentName: 'surat.jpg',
      ),
    );
    expect(sent.method, 'POST');
    expect(sent.url.path, '/api/mobile/leave');
    expect(sent.headers['content-type'], startsWith('multipart/form-data'));
    expect(sent.headers['Authorization'], startsWith('Bearer '));
    final body = latin1.decode(sent.bodyBytes);
    expect(body, contains('name="type"\r\n\r\nsick'));
    expect(body, contains('name="startDate"\r\n\r\n2026-12-05'));
    expect(body, contains('name="note"\r\n\r\nIstirahat di rumah\r\n'));
    expect(body, contains('filename="surat.jpg"'));
    expect(leave.id, '7');
    expect(leave.type, LeaveType.sick);
    expect(leave.attachmentLabel, '1 foto');
    expect(leave.seen, isFalse);
  });

  test('A rejected leave shows the server message', () async {
    final gateway = await _signedIn(
      (_) async => _json({
        'message': 'Tanggal itu sudah ada pengajuan izin/sakit.',
        'code': 'LEAVE_OVERLAP',
      }, 409),
    );
    expect(
      () => gateway.submitLeave(
        LeaveDraft(
          type: LeaveType.permit,
          startDate: DateTime(2026, 12, 5),
          endDate: DateTime(2026, 12, 5),
          reason: 'Urusan kampus',
        ),
      ),
      throwsA(
        isA<ServiceFailure>().having(
          (failure) => failure.message,
          'message',
          'Tanggal itu sudah ada pengajuan izin/sakit.',
        ),
      ),
    );
  });

  test('Admin leave calls use the right paths and check replies', () async {
    final paths = <String>[];
    var linkHost = 'office.test';
    var attachmentType = 'image/jpeg';
    final gateway = await _signedIn((request) async {
      paths.add('${request.method} ${request.url.path}?${request.url.query}');
      final path = request.url.path;
      if (path.endsWith('/admin/leave')) {
        return _json({
          'date': '2026-12-05',
          'summary': {'total': 2, 'sick': 1, 'permit': 1, 'unseen': 2},
          'requests': [
            _leaveJson(name: 'Peserta A'),
            _leaveJson(id: '8', type: 'permit', name: 'Peserta B', mime: null),
            {'id': 'rusak'},
          ],
        });
      }
      if (path.endsWith('/seen')) return _json(_leaveJson(seen: true));
      if (path.endsWith('/attachment')) {
        return http.Response.bytes(
          [1, 2, 3],
          200,
          headers: {'content-type': attachmentType},
        );
      }
      return _json({'url': 'https://$linkHost/api/mobile/admin/leave/7/x'});
    });

    final day = await gateway.adminLeave(DateTime(2026, 12, 5));
    expect(day.requests.map((leave) => leave.name), ['Peserta A', 'Peserta B']);
    expect((day.sick, day.permit), (1, 1));
    expect((await gateway.markLeaveSeen('7')).seen, isTrue);
    final attachment = await gateway.leaveAttachment('7');
    expect(attachment.bytes, [1, 2, 3]);
    expect(attachment.isImage, isTrue);
    expect((await gateway.leaveDownloadLink('7')).host, 'office.test');
    expect(paths, [
      'GET /api/mobile/admin/leave?date=2026-12-05',
      'POST /api/mobile/admin/leave/7/seen?',
      'GET /api/mobile/admin/leave/7/attachment?',
      'POST /api/mobile/admin/leave/7/attachment-link?',
    ]);

    attachmentType = 'text/html';
    await expectLater(
      gateway.leaveAttachment('7'),
      throwsA(isA<ServiceFailure>()),
    );
    linkHost = 'lain.test';
    await expectLater(
      gateway.leaveDownloadLink('7'),
      throwsA(isA<ServiceFailure>()),
    );
    await expectLater(
      gateway.markLeaveSeen('../7'),
      throwsA(isA<ServiceFailure>()),
    );
  });

  Future<void> showHistory(
    WidgetTester tester, {
    Future<LeaveRequest> Function(LeaveDraft draft)? onSubmitLeave,
  }) async {
    _phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ConnectedDashboard(
          access: const {'name': 'Tazkiyah Arrosyidah', 'role': 'participant'},
          records: const [
            {
              'date': '2026-12-04',
              'checkIn': {'at': '2026-12-04T00:40:00Z'},
              'checkOut': {'at': '2026-12-04T09:05:00Z'},
            },
            {
              'date': '2026-12-02',
              'checkIn': {'at': '2026-12-02T00:20:00Z'},
              'checkOut': {'at': '2026-12-02T09:05:00Z'},
            },
          ],
          leaves: [LeaveRequest.tryParse(_leaveJson(start: '2026-12-03'))!],
          onSubmitLeave:
              onSubmitLeave ?? (_) async => throw UnimplementedError(),
          office: const {
            'latitude': -7.328587,
            'longitude': 112.72936,
            'radiusMeters': 75,
          },
          historyLoaded: true,
          busy: false,
          now: DateTime.utc(2026, 12, 5, 2),
          onRefresh: () {},
          onCheckIn: () {},
          onCheckOut: () {},
          onLogout: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Riwayat'));
    await tester.pumpAndSettle();
  }

  testWidgets('Riwayat lists leave days with filters and markers', (
    tester,
  ) async {
    await showHistory(tester);
    expect(find.byKey(const ValueKey('open-leave-form')), findsOneWidget);
    expect(find.byKey(const ValueKey('leave-7')), findsOneWidget);
    expect(find.text('Demam · Istirahat di rumah'), findsOneWidget);
    expect(find.text('Terkirim · 1 lampiran'), findsOneWidget);
    expect(find.text('1 hari sakit'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'Kam 3 sakit')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'Jum 4 terlambat')), findsOneWidget);

    Future<void> filter(String label) async {
      final pill = find.widgetWithText(FilterPill, label);
      await tester.ensureVisible(pill);
      await tester.pumpAndSettle();
      await tester.tap(pill);
      await tester.pumpAndSettle();
    }

    await filter('Sakit');
    expect(find.byKey(const ValueKey('leave-7')), findsOneWidget);
    expect(find.textContaining('Masuk '), findsNothing);
    await filter('Izin');
    expect(find.byKey(const ValueKey('leave-7')), findsNothing);
    expect(find.text('Tidak ada catatan untuk filter ini.'), findsOneWidget);
    await filter('Terlambat');
    expect(find.text('Masuk 07.40 · Pulang 16.05'), findsOneWidget);
    expect(find.text('Masuk 07.20 · Pulang 16.05'), findsNothing);
    await filter('Hadir');
    expect(find.textContaining('Masuk '), findsNWidgets(2));
    expect(find.byKey(const ValueKey('leave-7')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sending from Riwayat ends on the sent screen and back', (
    tester,
  ) async {
    LeaveDraft? sent;
    await showHistory(
      tester,
      onSubmitLeave: (draft) async {
        sent = draft;
        return LeaveRequest(
          id: '9',
          type: draft.type,
          startDate: draft.startDate,
          endDate: draft.endDate,
          reason: draft.reason,
        );
      },
    );
    await tester.tap(find.byKey(const ValueKey('open-leave-form')));
    await tester.pumpAndSettle();
    expect(find.text('Kenapa tidak bisa hadir?'), findsOneWidget);
    await _tapVisible(tester, find.text('Izin'));
    await tester.pump();
    await _tapVisible(tester, find.text('Besok · 6 Des'));
    await _tapVisible(tester, find.text('Urusan kampus'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('leave-submit')));
    await tester.pumpAndSettle();
    expect(sent!.type, LeaveType.permit);
    expect(sent!.startDate, DateTime(2026, 12, 6));
    expect(sent!.attachment, isNull);
    expect(find.text('Pengajuan terkirim!'), findsOneWidget);
    expect(find.text('Izinmu sudah tercatat, Tazkiyah'), findsOneWidget);
    expect(find.text('Min, 6 Des'), findsOneWidget);
    expect(find.text('Tanpa lampiran'), findsOneWidget);
    await _tapVisible(tester, find.text('Lihat di Riwayat'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('open-leave-form')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sick leave needs a reason and proof before sending', (
    tester,
  ) async {
    _phone(tester, const Size(360, 740));
    LeaveDraft? sent;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: LeaveFormScreen(
          today: DateTime(2026, 12, 5),
          firstName: 'Tazkiyah',
          pickProof: (_) async => PickedProof(
            bytes: Uint8List.fromList([1, 2, 3]),
            name: 'surat-dokter.jpg',
          ),
          onSubmit: (draft) async {
            sent = draft;
            return LeaveRequest.tryParse(_leaveJson())!;
          },
        ),
      ),
    );
    Future<void> submit() async {
      await _tapVisible(tester, find.byKey(const ValueKey('leave-submit')));
    }

    await submit();
    expect(
      find.text('Pilih keterangan atau tulis alasan singkat.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('leave-note')),
      'Demam sejak semalam',
    );
    await submit();
    expect(find.textContaining('Sakit perlu bukti'), findsOneWidget);
    expect(sent, isNull);

    // Kotak bukti ada di bagian bawah daftar yang dibangun bertahap.
    await tester.scrollUntilVisible(
      find.text('Tambah foto'),
      200,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                widget.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await _tapVisible(tester, find.text('Tambah foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();
    expect(find.text('surat-dokter.jpg'), findsOneWidget);
    await submit();
    expect(sent!.type, LeaveType.sick);
    expect(sent!.note, 'Demam sejak semalam');
    expect(sent!.reason, isEmpty);
    expect(sent!.attachmentName, 'surat-dokter.jpg');
    expect(sent!.startDate, DateTime(2026, 12, 5));
    expect(find.text('Pengajuan terkirim!'), findsOneWidget);
    expect(find.text('Semoga cepat sembuh, Tazkiyah'), findsOneWidget);
    expect(find.text('1 foto'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin opens a leave, it is marked seen and can be downloaded', (
    tester,
  ) async {
    _phone(tester);
    final source = _FakeLeaveSource();
    final opened = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LeaveAdminSection(
            source: source,
            date: DateTime(2026, 12, 5),
            openLink: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1 sakit · 0 izin'), findsOneWidget);
    expect(find.byTooltip('Belum dilihat'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('admin-leave-7')));
    await tester.pumpAndSettle();
    expect(source.seenCalls, 1);
    expect(find.text('Sudah dilihat'), findsOneWidget);
    expect(find.textContaining('Lampiran PDF'), findsOneWidget);
    expect(find.text('"Demam · Istirahat di rumah"'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('leave-download')));
    await tester.pumpAndSettle();
    expect(source.links, ['7']);
    expect(opened.single.path, '/api/mobile/admin/leave/7/download');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Tazkiyah Arrosyidah'), findsOneWidget);
    expect(find.byTooltip('Belum dilihat'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
