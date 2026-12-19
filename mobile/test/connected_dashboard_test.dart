import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/attendance_schedule.dart';
import 'package:si_melayur/services/device_location.dart';
import 'package:si_melayur/theme/app_theme.dart';
import 'package:si_melayur/widgets/glass_widgets.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    List<Map<String, dynamic>> records = const [],
    bool loaded = true,
    String role = 'participant',
    AttendanceSchedule? schedule,
    Map<String, dynamic>? office = const {
      'latitude': -7.328587,
      'longitude': 112.72936,
      'radiusMeters': 75,
      'maxAccuracyMeters': 20,
    },
    DeviceLocator? locate,
  }) async {
    tester.view.resetPhysicalSize();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ThemeData theme = AppTheme.light();
    if (const bool.fromEnvironment('SAVE_DASHBOARD_PREVIEW')) {
      await tester.runAsync(() async {
        final text = FontLoader('PreviewText');
        text.addFont(
          Future.value(
            ByteData.sublistView(
              await File('C:/Windows/Fonts/arial.ttf').readAsBytes(),
            ),
          ),
        );
        await text.load();
        final icons = FontLoader('MaterialIcons');
        icons.addFont(
          Future.value(
            ByteData.sublistView(
              await File(
                'C:/dev/si-melayur/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
              ).readAsBytes(),
            ),
          ),
        );
        await icons.load();
      });
      theme = theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: 'PreviewText'),
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: RepaintBoundary(
          key: const ValueKey('preview'),
          child: ConnectedDashboard(
            access: {
              'name': 'Peserta Terverifikasi',
              'email': 'uji@example.com',
              'role': role,
            },
            office: office,
            locate: locate,
            records: records,
            historyLoaded: loaded,
            busy: false,
            now: schedule == null ? DateTime.utc(2026, 11, 8, 2) : null,
            schedule: schedule ?? const AttendanceSchedule(),
            onRefresh: () {},
            onCheckIn: () {},
            onCheckOut: () {},
            onLogout: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Mobile dashboard uses the account and server data with no overflow',
    (tester) async {
      await show(tester);
      expect(find.text('Halo, Peserta!\nSiap presensi?'), findsOneWidget);
      expect(find.text('--.--'), findsNWidgets(2));
      expect(find.text('Lihat lokasi & area presensi'), findsOneWidget);
      expect(find.text('Andi Pratama'), findsNothing);
      expect(tester.takeException(), isNull);
      if (const bool.fromEnvironment('SAVE_DASHBOARD_PREVIEW')) {
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('preview')),
          );
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File(
            '../.local-backups/integration/dashboard-preview.png',
          );
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    },
  );

  testWidgets(
    'Today uses Jakarta date and offers checkout after a server checkin',
    (tester) async {
      await show(
        tester,
        records: [
          {
            'date': '2026-11-08',
            'checkIn': {'at': '2026-11-08T00:28:00Z'},
          },
        ],
      );
      expect(find.text('07.28'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Presensi Pulang'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Presensi Masuk'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Profile and history show the same verified account without fake records',
    (tester) async {
      await show(tester);
      await tester.tap(find.byTooltip('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada catatan presensi'), findsOneWidget);
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Peserta Terverifikasi'), findsOneWidget);
      expect(find.text('uji@example.com'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Failed history load does not claim an empty successful history',
    (tester) async {
      await show(tester, loaded: false);
      await tester.tap(find.byTooltip('Riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Riwayat belum dimuat'), findsOneWidget);
      expect(find.text('Belum ada catatan presensi'), findsNothing);
    },
  );

  testWidgets(
    'Admin sees the participant name and recorded time from the API',
    (tester) async {
      await show(
        tester,
        role: 'admin',
        records: [
          {
            'name': 'Peserta dari Server',
            'date': '2026-11-08',
            'checkIn': {'at': '2026-11-08T00:45:00Z'},
          },
        ],
      );
      await tester.tap(find.byTooltip('Data Presensi'));
      await tester.pumpAndSettle();
      expect(find.text('Peserta dari Server'), findsOneWidget);
      expect(find.text('Masuk 07.45'), findsOneWidget);
    },
  );

  DeviceFix fixAt(double latitude, double longitude, {bool mocked = false}) =>
      DeviceFix(
        latitude: latitude,
        longitude: longitude,
        accuracy: 8,
        isMocked: mocked,
        capturedAt: DateTime.now(),
      );

  testWidgets('Jam masuk dan status terlambat berganti saat Beranda terbuka', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 11, 7, 21, 59, 59); // 04.59 WIB, 8 November
    await show(tester, schedule: AttendanceSchedule(clock: () => now));
    PillButton button() => tester.widget<PillButton>(find.byType(PillButton));
    expect(button().onPressed, isNull);
    expect(find.textContaining('dibuka pukul 05.00 WIB'), findsOneWidget);
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(button().onPressed, isNotNull);
    now = DateTime.utc(2026, 11, 8, 0, 30, 59);
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Tepat waktu 05.00–07.30 WIB'), findsOneWidget);
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('tercatat terlambat'), findsOneWidget);
    expect(button().onPressed, isNotNull);
    now = DateTime.utc(2026, 11, 8, 8, 29, 59);
    await tester.pump(const Duration(seconds: 1));
    expect(button().onPressed, isNotNull);
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(button().onPressed, isNull);
    expect(
      find.textContaining('ditutup sejak pukul 15.30 WIB'),
      findsOneWidget,
    );
  });

  testWidgets('Peta dan Beranda mengizinkan pulang hanya 15.30–18.00 WIB', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 11, 8, 8, 29, 59);
    await show(
      tester,
      schedule: AttendanceSchedule(clock: () => now),
      locate: () async => fixAt(-7.3286, 112.72936),
      records: [
        {
          'date': '2026-11-08',
          'checkIn': {'at': '2026-11-08T00:31:00Z'},
        },
      ],
    );
    PillButton button() => tester.widget<PillButton>(find.byType(PillButton));
    expect(find.text('Terlambat'), findsWidgets);
    expect(button().onPressed, isNull);
    await tester.tap(find.byTooltip('Lihat lokasi kantor'));
    await tester.pumpAndSettle();
    expect(find.text('Kamu di dalam area'), findsOneWidget);
    expect(find.textContaining('dibuka pukul 15.30 WIB'), findsOneWidget);
    expect(button().onPressed, isNull);
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(button().onPressed, isNotNull);
    now = DateTime.utc(2026, 11, 8, 11, 0, 59);
    await tester.pump(const Duration(seconds: 1));
    expect(button().onPressed, isNotNull);
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(button().onPressed, isNull);
    await tester.tap(find.byTooltip('Kembali ke beranda'));
    await tester.pumpAndSettle();
    expect(button().onPressed, isNull);
    expect(find.textContaining('18.00 WIB sudah lewat'), findsOneWidget);
  });

  testWidgets('Location screen shows inside status from the device fix', (
    tester,
  ) async {
    await show(tester, locate: () async => fixAt(-7.3286, 112.72936));
    await tester.tap(find.byTooltip('Lihat lokasi kantor'));
    await tester.pumpAndSettle();
    expect(find.text('Kantor DKP Jatim · radius 75 m'), findsOneWidget);
    expect(find.text('Kamu di dalam area'), findsOneWidget);
    expect(find.text('±8 m'), findsOneWidget);
    expect(find.text('Asli'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Kembali ke beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Di dalam area kantor'), findsOneWidget);
  });

  testWidgets('Location screen flags outside area and mocked location', (
    tester,
  ) async {
    await show(
      tester,
      locate: () async => fixAt(-7.335, 112.72936, mocked: true),
    );
    await tester.tap(find.byTooltip('Lihat lokasi kantor'));
    await tester.pumpAndSettle();
    // Urutan sama dengan server: lokasi palsu dinilai sebelum jarak.
    expect(find.text('Lokasi palsu terdeteksi'), findsOneWidget);
    expect(find.text('Palsu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Location screen flags a genuine reading outside the area', (
    tester,
  ) async {
    await show(tester, locate: () async => fixAt(-7.335, 112.72936));
    await tester.tap(find.byTooltip('Lihat lokasi kantor'));
    await tester.pumpAndSettle();
    expect(find.text('Kamu di luar area'), findsOneWidget);
    expect(find.text('Asli'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Location failure shows a dash instead of invented values', (
    tester,
  ) async {
    await show(
      tester,
      locate: () async => throw Exception('GPS tidak tersedia'),
    );
    await tester.tap(find.byTooltip('Lihat lokasi kantor'));
    await tester.pumpAndSettle();
    expect(find.text('Lokasi belum terbaca'), findsOneWidget);
    expect(find.text('-'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Beranda memakai tanggal dan jam WIB dari respons server', (
    tester,
  ) async {
    final schedule = AttendanceSchedule.fromResponse({
      'serverTime': '2026-11-08T05:12:00+07:00',
      'office': {
        'checkInOpens': '05:00',
        'checkOutOpens': '15:30',
        'checkOutCloses': '18:00',
      },
    });
    await show(
      tester,
      schedule: schedule,
      records: [
        {
          'date': '2026-11-07',
          'checkIn': {'at': '2026-11-07T00:11:00Z'},
        },
      ],
    );
    expect(find.text('05.12'), findsOneWidget);
    final button = tester.widget<PillButton>(find.byType(PillButton));
    expect(button.label, 'Presensi Masuk');
    expect(button.onPressed, isNotNull);
  });

  testWidgets('Missing office area keeps attendance disabled', (tester) async {
    await show(tester, office: null);
    expect(find.text('Area presensi belum disiapkan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Presensi Masuk'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.widget<PillButton>(find.byType(PillButton)).onPressed,
      isNull,
    );
  });

  testWidgets('History filter hides records without a check-in', (
    tester,
  ) async {
    await show(
      tester,
      records: [
        {
          'date': '2026-11-06',
          'checkIn': {'at': '2026-11-06T00:40:00Z'},
          'checkOut': {'at': '2026-11-06T09:05:00Z'},
        },
        {'date': '2026-11-05'},
      ],
    );
    await tester.tap(find.byTooltip('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk 07.40 · Pulang 16.05'), findsOneWidget);
    // Filter "Hadir" + legenda kartu rekap; kartu 07.40 berlabel Terlambat.
    expect(find.text('Hadir'), findsNWidgets(2));
    expect(find.widgetWithText(TonePill, 'Terlambat'), findsOneWidget);
    expect(find.text('Belum'), findsOneWidget);
    await tester.tap(find.text('Hadir').first);
    await tester.pumpAndSettle();
    expect(find.text('Belum'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('History has no "Belum pulang" status', (tester) async {
    await show(
      tester,
      records: [
        {
          'date': '2026-11-06',
          'checkIn': {'at': '2026-11-06T00:40:00Z'},
        },
      ],
    );
    await tester.tap(find.byTooltip('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk 07.40 · Pulang --.--'), findsOneWidget);
    expect(find.widgetWithText(TonePill, 'Terlambat'), findsOneWidget);
    expect(find.textContaining('Belum pulang'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
