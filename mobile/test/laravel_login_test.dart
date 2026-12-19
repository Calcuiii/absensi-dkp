import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/models/admin_attendance.dart';
import 'package:si_melayur/screens/admin/admin_login_screen.dart';
import 'package:si_melayur/screens/admin/admin_shell.dart';
import 'package:si_melayur/screens/common/connected_home.dart';
import 'package:si_melayur/screens/common/login_screen.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/laravel_gateway.dart';
import 'package:si_melayur/theme/app_theme.dart';

class LoginGateway extends LaravelGateway {
  final result = Completer<Map<String, dynamic>>();
  Map<String, dynamic> attendance = {'records': []};
  int attempts = 0;
  int signOuts = 0;
  @override
  Future<void> signOut() async {
    signOuts++;
    await super.signOut();
  }

  @override
  Future<Map<String, dynamic>> signIn() {
    attempts++;
    return result.future;
  }

  @override
  Future<Map<String, dynamic>> loadAttendance() async => attendance;

  Map<String, dynamic> roster = {
    'date': '2026-12-03',
    'summary': <String, dynamic>{},
    'participants': <Object>[],
  };
  int adminCalls = 0;

  @override
  Future<AdminRoster> adminRoster(DateTime? date) async {
    adminCalls++;
    return AdminRoster.fromJson(roster);
  }

  @override
  Future<AdminParticipantDetail> adminDetail(String id, DateTime date) async =>
      AdminParticipantDetail.fromJson({
        'date': '2026-12-03',
        'participant': {
          ...(roster['participants'] as List).first as Map<String, dynamic>,
          'periodStatus': 'ongoing',
        },
        'permissions': <Object>[],
      });
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await tester.pump();
}

Future<void> _pumpHome(WidgetTester tester, LoginGateway gateway) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: ConnectedHome(gateway: gateway),
    ),
  );
}

void main() {
  testWidgets('Participant logout closes the session and returns to login', (
    tester,
  ) async {
    final gateway = LoginGateway();
    await _pumpHome(tester, gateway);
    await _tapText(tester, 'Masuk dengan Google');
    gateway.result.complete({
      'name': 'Peserta Uji',
      'role': 'participant',
      'email': 'peserta@example.test',
    });
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Keluar');
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari akun?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Keluar'),
      ),
    );
    await tester.pumpAndSettle();
    expect(gateway.signOuts, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(ConnectedDashboard), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Footer opens the admin door and the back link returns', (
    tester,
  ) async {
    await _pumpHome(tester, LoginGateway());
    expect(find.text('© 2026 DKP Provinsi Jawa Timur'), findsOneWidget);
    await _tapText(tester, 'Akses Administrator');
    await tester.pumpAndSettle();
    expect(find.byType(AdminLoginScreen), findsOneWidget);
    expect(find.text('AKSES ADMINISTRATOR'), findsOneWidget);
    expect(find.text('Hanya akun PJ/admin yang terdaftar.'), findsOneWidget);
    expect(find.text('Khusus peserta magang/PKL'), findsNothing);
    await _tapText(tester, 'Kembali ke login peserta');
    await tester.pumpAndSettle();
    expect(find.byType(AdminLoginScreen), findsNothing);
    expect(find.text('Khusus peserta magang/PKL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Admin door rejects a participant account and drops the session',
    (tester) async {
      final gateway = LoginGateway();
      await _pumpHome(tester, gateway);
      await _tapText(tester, 'Akses Administrator');
      await tester.pumpAndSettle();
      await _tapText(tester, 'Masuk dengan Google');
      gateway.result.complete({'name': 'Peserta', 'role': 'participant'});
      await tester.pumpAndSettle();
      expect(gateway.signOuts, 1);
      expect(gateway.hasSession, isFalse);
      expect(
        find.text('Akun ini tidak terdaftar sebagai PJ/admin.'),
        findsOneWidget,
      );
      expect(find.byType(AdminLoginScreen), findsOneWidget);
      expect(find.byType(ConnectedDashboard), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Participant door rejects an admin account and points to admin', (
    tester,
  ) async {
    final gateway = LoginGateway();
    await _pumpHome(tester, gateway);
    await _tapText(tester, 'Masuk dengan Google');
    gateway.result.complete({'name': 'Admin', 'role': 'admin'});
    await tester.pumpAndSettle();
    expect(gateway.signOuts, 1);
    expect(gateway.hasSession, isFalse);
    expect(find.byType(AdminShell), findsNothing);
    expect(
      find.text(
        'Akun ini akun PJ/admin. Silakan masuk lewat Akses Administrator.',
      ),
      findsOneWidget,
    );
    expect(find.byType(LoginScreen), findsOneWidget);
    await _tapText(tester, 'Buka Akses Administrator');
    await tester.pumpAndSettle();
    expect(find.byType(AdminLoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Denied access leaves the user on the Google login screen', (
    tester,
  ) async {
    final gateway = LoginGateway();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ConnectedHome(gateway: gateway),
      ),
    );
    expect(find.text('Khusus peserta magang/PKL'), findsOneWidget);
    final button = find.text('Masuk dengan Google');
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
    expect(gateway.attempts, 1);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Masuk dengan Google'),
          )
          .onPressed,
      isNull,
    );
    gateway.result.completeError(
      const ServiceFailure('Akses peserta belum tersedia.'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Akses peserta belum tersedia.'), findsOneWidget);
    expect(find.byType(ConnectedDashboard), findsNothing);
    expect(find.text('Presensi Masuk'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Verified Laravel access opens the dashboard with the returned identity',
    (tester) async {
      final gateway = LoginGateway();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: ConnectedHome(gateway: gateway),
        ),
      );
      final button = find.text('Masuk dengan Google');
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      gateway.result.complete({
        'name': 'Peserta Terverifikasi',
        'role': 'participant',
        'email': 'uji@example.com',
      });
      await tester.pumpAndSettle();
      expect(find.text('Halo, Peserta!\nSiap presensi?'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Presensi Masuk'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Presensi Masuk'), findsOneWidget);
      expect(find.text('Andi Pratama'), findsNothing);
      expect(find.byType(ConnectedDashboard), findsOneWidget);
      expect(
        tester
            .widget<ConnectedDashboard>(find.byType(ConnectedDashboard))
            .onSubmitLeave,
        isNull,
      );
    },
  );

  testWidgets('Verified admins enter through the admin door', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = LoginGateway()
      ..roster = {
        'date': '2026-12-03',
        'checkInDeadline': '07:30',
        'summary': {'total': 1, 'checkedIn': 1, 'onTime': 1},
        'participants': [
          {
            'id': '7',
            'name': 'Peserta dari API',
            'email': 'peserta@example.com',
            'activity': 'Magang / PKL',
            'startDate': '2026-12-01',
            'endDate': '2026-12-31',
            'checkIn': {'at': '2026-12-03T00:32:00Z'},
            'checkOut': {'at': '2026-12-03T08:31:00Z'},
            'status': 'onTime',
          },
        ],
      };
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ConnectedHome(gateway: gateway),
      ),
    );
    await _tapText(tester, 'Akses Administrator');
    await tester.pumpAndSettle();
    await _tapText(tester, 'Masuk dengan Google');
    gateway.result.complete({
      'name': 'Admin Terverifikasi',
      'role': 'admin',
      'email': 'admin@example.com',
    });
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan Monitoring'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Peserta dari API'), findsOneWidget);
    await tester.tap(find.byTooltip('Data Presensi'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk 07.32'), findsOneWidget);
    expect(find.text('Keluar 15.31'), findsOneWidget);
    await tester.tap(find.text('Peserta dari API'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Peserta'), findsOneWidget);
    expect(find.text('07.32'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Admin Terverifikasi'), findsOneWidget);
    expect(find.text('admin@example.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
