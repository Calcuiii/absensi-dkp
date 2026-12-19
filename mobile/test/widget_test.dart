import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/app.dart';
import 'package:si_melayur/screens/common/login_screen.dart';
import 'package:si_melayur/screens/participant/location_screen.dart';
import 'package:si_melayur/screens/admin/admin_profile_screen.dart';
import 'package:si_melayur/services/device_location.dart';
import 'package:si_melayur/widgets/glass_widgets.dart';
import 'package:latlong2/latlong.dart';
import 'package:si_melayur/theme/app_theme.dart';

void main() {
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

  testWidgets(
    'Outside the office, the location slider cannot send attendance',
    (tester) async {
      var submissions = 0;
      final now = DateTime.utc(2026, 12, 1, 0, 15);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: LocationScreen(
            office: const LatLng(0, 0),
            radiusMeters: 2,
            maxAccuracyMeters: 10,
            now: () => now,
            locate: () async => DeviceFix(
              latitude: 0.0001,
              longitude: 0,
              accuracy: 3,
              isMocked: false,
              capturedAt: now,
            ),
            actionLabel: 'Presensi Masuk',
            onAction: () => submissions++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kamu di luar area'), findsOneWidget);
      final slider = find.byType(PillButton);
      await tester.ensureVisible(slider);
      expect(tester.widget<PillButton>(slider).onPressed, isNull);
      await tester.drag(slider, const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(submissions, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
