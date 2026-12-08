// Pratinjau tampilan Samudra Glass. Tidak berjalan pada `flutter test` biasa.
//
// flutter test test/samudra_glass_screenshots_test.dart \
//   --dart-define=SAVE_SAMUDRA_SCREENSHOTS=true \
//   --dart-define=SCREENSHOT_DIR=../../dokumen/screenshot/samudra-glass
//
// Data di bawah hanya contoh untuk pratinjau, bukan data server. Peta dasar
// OpenStreetMap tidak dimuat di lingkungan tes, jadi hanya area dan penanda
// yang terlihat.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/models/admin_attendance.dart';
import 'package:si_melayur/screens/admin/admin_shell.dart';
import 'package:si_melayur/screens/admin/admin_login_screen.dart';
import 'package:si_melayur/screens/common/login_screen.dart';
import 'package:si_melayur/screens/common/splash_screen.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/device_location.dart';
import 'package:si_melayur/theme/app_theme.dart';

const _enabled = bool.fromEnvironment('SAVE_SAMUDRA_SCREENSHOTS');
const _dir = String.fromEnvironment(
  'SCREENSHOT_DIR',
  defaultValue: '../../dokumen/screenshot/samudra-glass',
);
const _iconFont = String.fromEnvironment(
  'MATERIAL_ICONS_FONT',
  defaultValue: 'C:/dev/si-melayur/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
);

const _boundary = ValueKey('screenshot');

Future<void> _loadFonts(WidgetTester tester) => tester.runAsync(() async {
  final manrope = FontLoader('Manrope');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = await File('assets/fonts/Manrope-$weight.ttf').readAsBytes();
    manrope.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await manrope.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(
    Future.value(ByteData.sublistView(await File(_iconFont).readAsBytes())),
  );
  await icons.load();
});

Future<void> _pumpApp(
  WidgetTester tester,
  Widget home, {
  bool settle = true,
}) async {
  // flutter_test mematikan blur bayangan; nyalakan agar mirip perangkat.
  // Dikembalikan di akhir _save karena dicek sebelum tearDown.
  debugDisableShadows = false;
  // flutter_map menyimpan tile di folder cache aplikasi.
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (call) async => Directory.systemTemp.path,
  );
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (context, child) =>
          RepaintBoundary(key: _boundary, child: child),
      home: home,
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _save(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_boundary),
    );
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_dir/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
  debugDisableShadows = true;
}

Map<String, dynamic> _record(String date, String? inUtc, String? outUtc) => {
  'date': date,
  if (inUtc != null) 'checkIn': {'at': '${date}T$inUtc:00Z'},
  if (outUtc != null) 'checkOut': {'at': '${date}T$outUtc:00Z'},
};

Widget _dashboard({
  List<Map<String, dynamic>> records = const [],
  DeviceFix? fix,
}) => ConnectedDashboard(
  access: const {
    'name': 'Tazkiyah Arrosyidah',
    'email': 'peserta@example.com',
    'role': 'participant',
    'institution': 'Universitas Contoh',
    'startDate': '2026-10-01',
    'endDate': '2026-12-31',
  },
  office: const {
    'latitude': -7.328587,
    'longitude': 112.72936,
    'radiusMeters': 100,
    'maxAccuracyMeters': 20,
  },
  records: records,
  historyLoaded: true,
  busy: false,
  now: DateTime.utc(2026, 12, 3, 0, 52),
  locate: () async =>
      fix ??
      DeviceFix(
        latitude: -7.32898,
        longitude: 112.72960,
        accuracy: 8,
        isMocked: false,
        capturedAt: DateTime.utc(2026, 12, 3, 0, 52),
      ),
  onRefresh: () {},
  onCheckIn: () {},
  onCheckOut: () {},
  onLogout: () {},
);

final _week = [
  _record('2026-12-02', '00:48', '09:05'),
  _record('2026-12-01', '01:12', '09:02'),
  _record('2026-11-30', '00:55', '09:10'),
  _record('2026-11-27', '00:41', '09:00'),
];

void main() {
  testWidgets('Login', (tester) async {
    await _loadFonts(tester);
    await _pumpApp(tester, LoginScreen(onSignIn: () {}, onOpenAdmin: () {}));
    final logos = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(logos, hasLength(2));
    final context = tester.element(find.byType(LoginScreen));
    await tester.runAsync(
      () => Future.wait([
        for (final logo in logos) precacheImage(logo.image, context),
      ]),
    );
    await tester.pumpAndSettle();
    await _save(tester, 'login');
    await _pumpApp(
      tester,
      AdminLoginScreen(
        onSignIn: () {},
        onPasswordSignIn: (_, _) async {},
        onBack: () {},
      ),
    );
    expect(find.byType(Image), findsNothing);
    await _save(tester, 'login-admin');
  }, skip: !_enabled);

  testWidgets('Login loading', (tester) async {
    await _loadFonts(tester);
    await _pumpApp(
      tester,
      LoginScreen(onSignIn: () {}, busy: true),
      settle: false,
    );
    await _save(tester, 'login-loading');
  }, skip: !_enabled);

  testWidgets('Splash', (tester) async {
    await _loadFonts(tester);
    await _pumpApp(
      tester,
      const SplashScreen(destination: SizedBox()),
      settle: false,
    );
    await _save(tester, 'splash');
    await tester.pump(const Duration(seconds: 2));
  }, skip: !_enabled);

  testWidgets('Beranda belum masuk', (tester) async {
    await _loadFonts(tester);
    await _pumpApp(tester, _dashboard(records: _week));
    await _save(tester, '01-beranda');
  }, skip: !_enabled);

  testWidgets('Beranda sudah masuk', (tester) async {
    await _loadFonts(tester);
    await _pumpApp(
      tester,
      _dashboard(records: [_record('2026-12-03', '00:46', null), ..._week]),
    );
    await _save(tester, '02-beranda-sudah-masuk');
  }, skip: !_enabled);

  testWidgets('Lokasi', (tester) async {
    await _loadFonts(tester);
    await _pumpApp(tester, _dashboard(records: _week));
    await tester.tap(find.byTooltip('Lihat lokasi kantor'));
    await tester.pumpAndSettle();
    await _save(tester, '03-lokasi');
  }, skip: !_enabled);

  testWidgets('Riwayat', (tester) async {
    await _loadFonts(tester);
    await _pumpApp(
      tester,
      _dashboard(records: [_record('2026-12-03', '00:46', null), ..._week]),
    );
    await tester.tap(find.byTooltip('Riwayat'));
    await tester.pumpAndSettle();
    await _save(tester, '04-riwayat');
  }, skip: !_enabled);

  testWidgets('Profil', (tester) async {
    await _loadFonts(tester);
    await _pumpApp(tester, _dashboard(records: _week));
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    await _save(tester, '05-profil');
  }, skip: !_enabled);

  Future<void> pumpAdmin(WidgetTester tester) async {
    await _loadFonts(tester);
    await _pumpApp(
      tester,
      AdminShell(
        access: const {
          'name': 'Admin Contoh',
          'email': 'admin@example.com',
          'role': 'admin',
        },
        source: _PreviewAdmin(),
        onLogout: () {},
      ),
    );
  }

  testWidgets('Admin ringkasan', (tester) async {
    await pumpAdmin(tester);
    await _save(tester, 'admin-ringkasan');
  }, skip: !_enabled);

  testWidgets('Admin data presensi', (tester) async {
    await pumpAdmin(tester);
    await tester.tap(find.byTooltip('Data Presensi'));
    await tester.pumpAndSettle();
    await _save(tester, 'admin-data-presensi');
  }, skip: !_enabled);

  testWidgets('Admin detail peserta', (tester) async {
    await pumpAdmin(tester);
    await tester.tap(find.text('Peserta Satu'));
    await tester.pumpAndSettle();
    await _save(tester, 'admin-detail-peserta');
  }, skip: !_enabled);

  testWidgets('Admin profil', (tester) async {
    await pumpAdmin(tester);
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    await _save(tester, 'admin-profil');
  }, skip: !_enabled);
}

/// Data contoh untuk pratinjau admin; bukan data server.
class _PreviewAdmin implements AdminDataSource {
  static Map<String, dynamic> _row(
    String id,
    String name,
    String institution,
    String status, {
    String? inUtc,
    String? outUtc,
  }) => {
    'id': id,
    'name': name,
    'email': 'peserta$id@example.com',
    'institution': institution,
    'activity': 'Magang / PKL',
    'startDate': '2026-10-01',
    'endDate': '2026-12-31',
    'checkIn': inUtc == null
        ? null
        : {
            'at': '2026-12-03T$inUtc:00Z',
            'latitude': -7.328612,
            'longitude': 112.729402,
            'accuracy': 8,
            'distanceMeters': 4.2,
          },
    'checkOut': outUtc == null ? null : {'at': '2026-12-03T$outUtc:00Z'},
    'status': status,
  };

  final _rows = [
    _row(
      '1',
      'Peserta Satu',
      'Universitas Contoh',
      'onTime',
      inUtc: '00:46',
      outUtc: '09:02',
    ),
    _row('2', 'Peserta Dua', 'Politeknik Contoh', 'late', inUtc: '01:18'),
    _row('3', 'Peserta Tiga', 'SMK Contoh', 'onTime', inUtc: '00:55'),
    _row('4', 'Peserta Empat', 'Universitas Contoh', 'notCheckedIn'),
  ];

  @override
  Future<AdminRoster> adminRoster(DateTime? date) async =>
      AdminRoster.fromJson({
        'date': '2026-12-03',
        'checkInDeadline': '07:30',
        'summary': {
          'total': 4,
          'checkedIn': 3,
          'onTime': 2,
          'late': 1,
          'notCheckedIn': 1,
          'permission': 0,
        },
        'participants': _rows,
        'permissionsTracked': false,
      });

  @override
  Future<AdminParticipantDetail> adminDetail(String id, DateTime date) async =>
      AdminParticipantDetail.fromJson({
        'date': '2026-12-03',
        'participant': {
          ..._rows.firstWhere((row) => row['id'] == id),
          'periodStatus': 'ongoing',
        },
        'permissions': <Object>[],
        'permissionsTracked': false,
      });

  @override
  Future<Uri> adminExportLink(DateTime date) async =>
      Uri.parse('https://example.com/presensi.csv');
}
