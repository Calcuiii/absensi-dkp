import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:si_melayur/screens/admin/admin_shell.dart';
import 'package:si_melayur/services/attendance_schedule.dart';
import 'package:si_melayur/services/laravel_gateway.dart';

const initial = AttendanceSchedule(revision: 4);

http.Response _json(Map<String, dynamic> data, [int status = 200]) =>
    http.Response(
      jsonEncode(data),
      status,
      headers: {'content-type': 'application/json'},
    );

Future<void> openSettings(
  WidgetTester tester,
  http.Response Function(http.Request) schedule,
) async {
  tester.view.physicalSize = const Size(720, 1440);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final gateway = LaravelGateway(
    endpoint: Uri.parse('https://example.test/api/mobile'),
    client: MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer ${'a' * 64}');
      if (request.url.path == '/api/mobile/admin/attendance') {
        return _json({
          'date': '2026-12-18',
          'summary': {},
          'participants': [],
          'checkInDeadline': '07:30',
        });
      }
      expect(request.url.path, '/api/mobile/admin/schedule');
      return schedule(request);
    }),
  )..useSessionForTesting('a' * 64);
  await tester.pumpWidget(
    MaterialApp(
      home: AdminShell(
        access: const {'role': 'admin'},
        source: gateway,
        onLogout: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Profil'));
  await tester.pumpAndSettle();
  final menu = find.byKey(const ValueKey('profile-schedule'));
  await tester.ensureVisible(menu);
  await tester.tap(menu);
  await tester.pumpAndSettle();
}

Future<void> choose(
  WidgetTester tester,
  String field,
  String hour,
  String minute,
) async {
  final row = find.byKey(ValueKey(field));
  await tester.ensureVisible(row);
  await tester.tap(row);
  await tester.pumpAndSettle();
  final inputs = find.byType(EditableText);
  await tester.enterText(inputs.at(0), hour);
  await tester.enterText(inputs.at(1), minute);
  await tester.tap(find.text('Pilih'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Profil admin memuat jam, meninjau, membatalkan, lalu menyimpan',
    (tester) async {
      final sent = <Map<String, dynamic>>[];
      await openSettings(tester, (request) {
        if (request.method == 'GET') {
          return _json({'schedule': initial.toJson()});
        }
        expect(request.method, 'PUT');
        final data = jsonDecode(request.body) as Map<String, dynamic>;
        sent.add(data);
        return _json({
          'schedule': {...data, 'revision': 5},
        });
      });
      for (final value in ['05.00', '07.30', '15.30', '18.00']) {
        expect(find.text(value), findsOneWidget);
      }
      expect(find.textContaining('hingga 15.29 WIB'), findsOneWidget);
      await choose(tester, 'checkOutOpens', '16', '10');
      expect(find.textContaining('hingga 16.09 WIB'), findsOneWidget);
      expect(find.textContaining('mengikuti jam 16.10 WIB'), findsOneWidget);
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(sent, isEmpty);
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();
      expect(sent.single, {...initial.toJson(), 'checkOutOpens': '16:10'});
      expect(find.text('Jam presensi baru sudah berlaku.'), findsOneWidget);
    },
  );

  testWidgets('urutan jam salah tidak dapat disimpan', (tester) async {
    await openSettings(tester, (request) {
      expect(request.method, 'GET');
      return _json({'schedule': initial.toJson()});
    });
    final save = find.widgetWithText(FilledButton, 'Simpan perubahan');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await choose(tester, 'checkInOpens', '07', '30');
    expect(find.textContaining('harus lebih awal'), findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await choose(tester, 'checkInDeadline', '08', '00');
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    await choose(tester, 'checkOutCloses', '14', '10');
    expect(find.textContaining('Batas pulang harus'), findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
  });

  testWidgets('konflik dua admin meminta muat ulang tanpa menimpa jadwal', (
    tester,
  ) async {
    var changed = false;
    await openSettings(tester, (request) {
      if (request.method == 'GET') {
        return _json({
          'schedule': changed
              ? {...initial.toJson(), 'checkOutOpens': '15:45', 'revision': 5}
              : initial.toJson(),
        });
      }
      changed = true;
      return _json({
        'code': 'SCHEDULE_CHANGED',
        'message': 'Jadwal sudah diubah admin lain.',
      }, 409);
    });
    await choose(tester, 'checkOutOpens', '16', '00');
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(find.text('Jadwal sudah diubah admin lain.'), findsOneWidget);
    await tester.tap(find.text('Muat ulang jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('15.45'), findsOneWidget);
    expect(find.text('16.00'), findsNothing);
  });

  testWidgets('server lama tidak menampilkan jam bawaan seolah-olah aktif', (
    tester,
  ) async {
    await openSettings(tester, (_) => _json({}, 404));
    expect(find.textContaining('belum tersedia di server'), findsOneWidget);
    expect(find.text('Simpan perubahan'), findsNothing);
  });

  test('jadwal peserta tanpa titik aktif tetap mengikuti waktu server', () {
    final hours = AttendanceSchedule.fromResponse({
      'office': null,
      'serverTime': '2026-12-18T09:09:01Z',
      'schedule': {
        ...initial.toJson(),
        'checkOutOpens': '16:10',
        'checkOutCloses': '17:50',
      },
    });
    expect(hours.lastCheckIn, '16.09');
    expect(
      hours.blockedReason(hours.nowWib(), checkingOut: true),
      contains('16.10'),
    );
    expect(hours.blockedReason(hours.nowWib(), checkingOut: false), isNull);
    expect(
      hours.blockedReason(DateTime(2026, 12, 18, 16, 10), checkingOut: false),
      isNotNull,
    );
    expect(
      hours.blockedReason(
        DateTime(2026, 12, 18, 17, 50, 59),
        checkingOut: true,
      ),
      isNull,
    );
    expect(
      hours.blockedReason(DateTime(2026, 12, 18, 17, 51), checkingOut: true),
      isNotNull,
    );
  });
}
