import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/screens/common/connected_home.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/laravel_gateway.dart';
import 'package:si_melayur/theme/app_theme.dart';

class LoginGateway extends LaravelGateway {
  final result = Completer<Map<String, dynamic>>();
  int attempts = 0;
  @override
  Future<Map<String, dynamic>> signIn() {
    attempts++;
    return result.future;
  }

  @override
  Future<Map<String, dynamic>> loadAttendance() async => {'records': []};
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
    expect(find.text('Presensi magang'), findsOneWidget);
    final button = find.text('Masuk dengan Google');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(gateway.attempts, 1);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Masuk dengan Google'),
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
      await tester.tap(button);
      await tester.pump();
      gateway.result.complete({
        'name': 'Peserta Terverifikasi',
        'role': 'participant',
        'email': 'uji@example.com',
      });
      await tester.pumpAndSettle();
      expect(find.text('Peserta Terverifikasi'), findsOneWidget);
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
}
