import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:si_melayur/models/admin_attendance.dart';
import 'package:si_melayur/screens/admin/admin_shell.dart';
import 'package:si_melayur/services/laravel_gateway.dart';
import 'package:si_melayur/theme/app_theme.dart';

// Data palsu khusus tes.
Map<String, dynamic> _row(
  String id,
  String name,
  String status, {
  String? inAt,
  String? outAt,
  String institution = 'Universitas Uji',
}) => {
  'id': id,
  'name': name,
  'email': 'peserta$id@example.test',
  'institution': institution,
  'activity': 'Magang / PKL',
  'startDate': '2026-12-01',
  'endDate': '2026-12-31',
  'checkIn': inAt == null
      ? null
      : {
          'at': inAt,
          'latitude': -7.328587,
          'longitude': 112.72936,
          'accuracy': 10,
          'distanceMeters': 3.4,
        },
  'checkOut': outAt == null ? null : {'at': outAt},
  'status': status,
};

Map<String, dynamic> _roster(String date, List<Map<String, dynamic>> rows) => {
  'date': date,
  'checkInDeadline': '07:30',
  'summary': {
    'total': rows.length,
    'checkedIn': rows.where((r) => r['checkIn'] != null).length,
    'onTime': rows.where((r) => r['status'] == 'onTime').length,
    'late': rows.where((r) => r['status'] == 'late').length,
    'notCheckedIn': rows.where((r) => r['status'] == 'notCheckedIn').length,
    'permission': 0,
  },
  'participants': rows,
  'permissionsTracked': false,
};

class _Source implements AdminDataSource {
  final requested = <String?>[];
  final exported = <DateTime>[];
  ServiceFailure? failure;

  final today = [
    _row(
      '1',
      'Ayu Tepat',
      'onTime',
      inAt: '2026-12-03T00:27:00+00:00',
      outAt: '2026-12-03T09:05:00+00:00',
    ),
    _row('2', 'Budi Telat', 'late', inAt: '2026-12-03T01:15:00+00:00'),
    _row('3', 'Citra Belum', 'notCheckedIn', institution: ''),
  ];

  @override
  Future<AdminRoster> adminRoster(DateTime? date) async {
    requested.add(date == null ? null : apiDate(date));
    if (failure != null) throw failure!;
    return AdminRoster.fromJson(
      date == null
          ? _roster('2026-12-03', today)
          : _roster(apiDate(date), [_row('1', 'Ayu Tepat', 'notCheckedIn')]),
    );
  }

  @override
  Future<AdminParticipantDetail> adminDetail(String id, DateTime date) async =>
      AdminParticipantDetail.fromJson({
        'date': apiDate(date),
        'participant': {
          ...today.firstWhere((row) => row['id'] == id),
          'periodStatus': 'ongoing',
        },
        'placement': null,
        'supervisor': null,
        'permissions': <Object>[],
        'permissionsTracked': false,
      });

  @override
  Future<Uri> adminExportLink(DateTime date) async {
    exported.add(date);
    return Uri.parse('https://office.test/export.csv');
  }
}

Future<List<Uri>> _pump(
  WidgetTester tester,
  AdminDataSource source, {
  ValueChanged<String>? onSessionEnded,
}) async {
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final opened = <Uri>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: AdminShell(
        access: const {
          'name': 'PJ Uji',
          'email': 'pj@example.test',
          'role': 'admin',
        },
        source: source,
        onLogout: () {},
        onSessionEnded: onSessionEnded,
        openLink: (uri) async {
          opened.add(uri);
          return true;
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opened;
}

Finder _visible(String text) => find.text(text);

void main() {
  testWidgets('Summary shows server counts and statuses for today', (
    tester,
  ) async {
    final source = _Source();
    await _pump(tester, source);

    expect(source.requested, [null]);
    expect(_visible('Ringkasan Monitoring'), findsOneWidget);
    expect(_visible('Kamis, 3 Desember 2026'), findsOneWidget);
    expect(_visible('Total Peserta'), findsOneWidget);
    expect(_visible('Izin/Sakit Tercatat'), findsOneWidget);
    expect(_visible('3 peserta'), findsOneWidget);
    expect(_visible('Masuk 07.27   Keluar 16.05'), findsOneWidget);
    expect(_visible('Masuk 08.15   Keluar —'), findsOneWidget);
    expect(_visible('Terlambat'), findsWidgets);
    expect(_visible('Belum masuk'), findsOneWidget);
    expect(_visible('Magang / PKL • Universitas Uji'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'budi');
    await tester.pumpAndSettle();
    expect(_visible('1 peserta'), findsOneWidget);
    expect(_visible('Ayu Tepat'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.byTooltip('Filter status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum masuk').last);
    await tester.pumpAndSettle();
    expect(_visible('Citra Belum'), findsOneWidget);
    expect(_visible('Budi Telat'), findsNothing);

    await tester.tap(find.byTooltip('Informasi ringkasan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('sesudah pukul 07.30 WIB'), findsOneWidget);
    expect(find.textContaining('izin/sakit belum tersedia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Data Presensi filters, changes date and exports CSV', (
    tester,
  ) async {
    final source = _Source();
    final opened = await _pump(tester, source);
    await tester.tap(find.byTooltip('Data Presensi'));
    await tester.pumpAndSettle();

    expect(_visible('Daftar Peserta'), findsOneWidget);
    expect(_visible('Tepat waktu'), findsWidgets);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Terlambat'));
    await tester.pumpAndSettle();
    expect(_visible('Budi Telat'), findsOneWidget);
    expect(_visible('Ayu Tepat'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Unduh rekap CSV'));
    await tester.pumpAndSettle();
    expect(source.exported.single, DateTime(2026, 12, 3));
    expect(opened.single, Uri.parse('https://office.test/export.csv'));

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
    expect(source.requested, [null, '2026-12-02']);
    expect(_visible('Rabu, 2 Desember 2026'), findsOneWidget);
    expect(_visible('Masuk —'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Data Presensi skips izin/sakit on servers without it', (
    tester,
  ) async {
    final requested = <String>[];
    final gateway = LaravelGateway(
      endpoint: Uri.parse('https://office.test/api/mobile'),
      client: MockClient((request) async {
        requested.add(request.url.path);
        if (request.url.path.endsWith('/admin/leave')) {
          return http.Response(
            jsonEncode({
              'message': 'The route api/mobile/admin/leave could not be found.',
            }),
            404,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode(
            _roster('2026-12-03', [_row('1', 'Peserta Uji', 'notCheckedIn')]),
          ),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    )..useSessionForTesting('a' * 64);

    await _pump(tester, gateway);
    await tester.tap(find.byTooltip('Data Presensi'));
    await tester.pumpAndSettle();

    expect(find.text('Peserta Uji'), findsWidgets);
    expect(find.text('Coba lagi'), findsNothing);
    expect(requested, isNot(contains('/api/mobile/admin/leave')));
  });

  testWidgets('Tomorrow shows scheduled leave without loading attendance', (
    tester,
  ) async {
    final attendanceDates = <String?>[];
    final leaveDates = <String?>[];
    final gateway = LaravelGateway(
      endpoint: Uri.parse('https://office.test/api/mobile'),
      client: MockClient((request) async {
        final date = request.url.queryParameters['date'];
        final Object body;
        if (request.url.path.endsWith('/admin/leave')) {
          leaveDates.add(date);
          body = {
            'date': date,
            'requests': [
              if (date == '2026-12-04')
                {
                  'id': '1',
                  'name': 'Peserta Izin Besok',
                  'type': 'permit',
                  'startDate': date,
                  'endDate': date,
                },
            ],
          };
        } else {
          attendanceDates.add(date);
          body = _roster('2026-12-03', [])..['permissionsTracked'] = true;
        }
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    )..useSessionForTesting('a' * 64);

    await _pump(tester, gateway);
    await tester.tap(find.byTooltip('Data Presensi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4'));
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();

    expect(attendanceDates, [null]);
    expect(leaveDates, ['2026-12-03', '2026-12-04']);
    expect(find.text('Jumat, 4 Desember 2026'), findsOneWidget);
    expect(find.text('Peserta Izin Besok'), findsOneWidget);
    expect(find.text('Daftar Peserta'), findsNothing);
    expect(find.byTooltip('Unduh rekap CSV'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Detail shows SI-MELAYUR data and honest empty fields', (
    tester,
  ) async {
    await _pump(tester, _Source());
    await tester.tap(find.text('Ayu Tepat'));
    await tester.pumpAndSettle();

    expect(_visible('Detail Peserta'), findsOneWidget);
    expect(_visible('Sedang Berlangsung'), findsOneWidget);
    expect(_visible('peserta1@example.test'), findsOneWidget);
    expect(_visible('1 Des 2026 – 31 Des 2026'), findsOneWidget);
    expect(_visible('Belum tercatat'), findsNWidgets(2));
    expect(_visible('07.27'), findsOneWidget);
    expect(_visible('16.05'), findsOneWidget);
    expect(find.textContaining('-7.328587, 112.729360'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('0 catatan'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.textContaining('Pencatatan izin/sakit belum tersedia'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ended sessions are reported back to the app', (tester) async {
    final ended = <String>[];
    final source = _Source()
      ..failure = const ServiceFailure('Sesi berakhir.', sessionEnded: true);
    await _pump(tester, source, onSessionEnded: ended.add);
    expect(ended, ['Sesi berakhir.']);
  });

  test('Gateway calls the admin endpoints with the session token', () async {
    final seen = <String>[];
    final gateway = LaravelGateway(
      endpoint: Uri.parse('https://office.test/api/mobile'),
      client: MockClient((request) async {
        seen.add('${request.method} ${request.url.path}?${request.url.query}');
        final body = switch (request.url.path) {
          '/api/mobile/login/admin' => {
            'token': 'sesi-uji',
            'access': {'role': 'admin', 'name': 'PJ Uji'},
          },
          '/api/mobile/admin/attendance' => _roster('2026-12-02', []),
          '/api/mobile/admin/attendance/export' => {
            'url': 'https://evil.test/export.csv',
          },
          _ => {
            'date': '2026-12-02',
            'participant': {..._row('9', 'Uji', 'notCheckedIn')},
            'permissions': <Object>[],
          },
        };
        expect(
          request.headers['Authorization'],
          request.url.path.endsWith('/login/admin')
              ? isNull
              : 'Bearer sesi-uji',
        );
        return http.Response(
          jsonEncode(body),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await gateway.loginWithPassword('pj@example.test', 'sandi-uji');
    final roster = await gateway.adminRoster(DateTime(2026, 12, 2));
    final detail = await gateway.adminDetail('9', DateTime(2026, 12, 2));
    expect(roster.participants, isEmpty);
    expect(detail.participant.name, 'Uji');
    await expectLater(
      gateway.adminExportLink(DateTime(2026, 12, 2)),
      throwsA(isA<ServiceFailure>()),
    );
    await expectLater(
      gateway.adminDetail('../9', DateTime(2026, 12, 2)),
      throwsA(isA<ServiceFailure>()),
    );
    expect(seen, [
      'POST /api/mobile/login/admin?',
      'GET /api/mobile/admin/attendance?date=2026-12-02',
      'GET /api/mobile/admin/attendance/9?date=2026-12-02',
      'POST /api/mobile/admin/attendance/export?date=2026-12-02',
    ]);
  });
}
