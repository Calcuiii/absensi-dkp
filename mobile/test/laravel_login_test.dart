import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/screens/common/connected_home.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/laravel_gateway.dart';
import 'package:si_melayur/theme/app_theme.dart';

class LoginGateway extends LaravelGateway {
  final result = Completer<Map<String, dynamic>>();
  Map<String, dynamic> attendance = {'records': []};
  int attempts = 0;
  @override
  Future<Map<String, dynamic>> signIn() {
    attempts++;
    return result.future;
  }

  @override
  Future<Map<String, dynamic>> loadAttendance() async => attendance;
}

void main() {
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
    },
  );

  testWidgets('Verified admins see the new tabs with server records', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = LoginGateway()
      ..attendance = {
        'date': '2026-12-03',
        'records': [
          {
            'name': 'Peserta dari API',
            'checkIn': {'at': '2026-12-03T00:32:00Z'},
            'checkOut': {'at': '2026-12-03T08:31:00Z'},
          },
        ],
      };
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
    gateway.result.complete({
      'name': 'Admin Terverifikasi',
      'role': 'admin',
      'email': 'admin@example.com',
    });
    await tester.pumpAndSettle();
    expect(find.text('Ringkasan Monitoring'), findsOneWidget);
    expect(find.text('Peserta dari API'), findsOneWidget);
    await tester.tap(find.byTooltip('Data Presensi'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk 07.32'), findsOneWidget);
    expect(find.text('Pulang 15.31'), findsOneWidget);
    await tester.tap(find.text('Peserta dari API'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Presensi'), findsOneWidget);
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
