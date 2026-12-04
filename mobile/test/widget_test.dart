import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/app.dart';
import 'package:si_melayur/screens/common/login_screen.dart';
import 'package:si_melayur/screens/participant/participant_shell.dart';
import 'package:si_melayur/screens/participant/attendance_screen.dart';
import 'package:si_melayur/screens/admin/admin_profile_screen.dart';
import 'package:si_melayur/models/models.dart';
import 'package:si_melayur/theme/app_theme.dart';

void main() {
  testWidgets(
    'Participant logout returns to login after the login route was removed',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light(), home: const ParticipantShell()),
      );
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      final logout = find.text('Keluar / Ganti Akun');
      await tester.scrollUntilVisible(
        logout,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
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

  testWidgets('Missing API configuration disables Google sign-in', (
    tester,
  ) async {
    await tester.pumpWidget(
      const SiMelayurApp(configurationError: 'Konfigurasi belum tersedia.'),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(OutlinedButton, 'Masuk dengan Google');
    await tester.ensureVisible(button);
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    expect(find.text('Konfigurasi belum tersedia.'), findsOneWidget);
    expect(find.text('Akses administrator'), findsNothing);
    expect(find.text('Presensi Masuk'), findsNothing);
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
}
