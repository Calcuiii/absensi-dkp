import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/app.dart';
import 'package:si_melayur/screens/common/firebase_app.dart';
import 'package:si_melayur/screens/common/login_screen.dart';
import 'package:si_melayur/screens/participant/participant_shell.dart';
import 'package:si_melayur/screens/participant/attendance_screen.dart';
import 'package:si_melayur/screens/admin/admin_profile_screen.dart';
import 'package:si_melayur/screens/admin/attendance_data_screen.dart';
import 'package:si_melayur/models/models.dart';
import 'package:si_melayur/theme/app_theme.dart';

void main() {
  testWidgets(
    'Participant logout returns to login after the login route was removed',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light(), home: const ParticipantShell()),
      );
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      final logout = find.text('Keluar / Ganti Akun');
      await tester.scrollUntilVisible(
        logout,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(logout);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(ParticipantShell), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Admin logout returns to login from the first route', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const AdminProfileScreen()),
    );
    final logout = find.text('Keluar / Ganti Akun');
    await tester.scrollUntilVisible(
      logout,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(logout);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Missing cloud configuration never enters a simulated real session',
    (tester) async {
      await tester.pumpWidget(
        const FirebaseAppShell(
          configurationError: 'Konfigurasi belum tersedia.',
        ),
      );
      expect(find.text('Layanan belum disiapkan'), findsOneWidget);
      expect(find.text('Lihat demo dengan data contoh'), findsOneWidget);
      expect(find.text('Presensi Masuk'), findsNothing);
    },
  );

  testWidgets('Demo keeps an explicit data label and completes login', (
    tester,
  ) async {
    await tester.pumpWidget(const SiMelayurApp());
    expect(find.text('MODE DEMO • DATA CONTOH'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.ensureVisible(find.text('Buka demo peserta'));
    await tester.tap(find.text('Buka demo peserta'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(ParticipantShell), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Invalid simulated location disables attendance confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1260);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const AttendanceScreen()),
    );
    await tester.pump(const Duration(seconds: 1));
    final dropdown = find.byType(DropdownButton<LocationCheckState>);
    await tester.ensureVisible(dropdown);
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Di luar area').last);
    await tester.pumpAndSettle();
    expect(find.text('Di luar area presensi'), findsOneWidget);
    final confirmation = find.widgetWithText(
      ElevatedButton,
      'Presensi belum dapat dilakukan',
    );
    final button = tester.widget<ElevatedButton>(confirmation);
    expect(button.onPressed, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin demo opens the selected participant and their times', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(340, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const SiMelayurApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final openAdmin = find.text('Buka demo admin');
    await tester.ensureVisible(openAdmin);
    await tester.tap(openAdmin);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Data Presensi'));
    await tester.pumpAndSettle();
    final participant = find.text('Siti Rahma');
    final list = find.descendant(
      of: find.byType(AttendanceDataScreen),
      matching: find.byType(ListView),
    );
    final scrollable = find
        .descendant(of: list, matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(participant, 130, scrollable: scrollable);
    await tester.pumpAndSettle();
    await tester.tap(participant);
    await tester.pumpAndSettle();

    expect(find.text('Siti Rahma'), findsOneWidget);
    expect(find.text('07.45'), findsOneWidget);
    expect(find.text('07.28'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
