// Tangkapan layar Pengaturan Area Presensi. Tidak berjalan pada `flutter test`
// biasa.
//
// flutter test test/area_presensi_screenshots_test.dart \
//   --dart-define=SAVE_AREA_SCREENSHOTS=true \
//   --dart-define=SCREENSHOT_DIR=../../../dokumen/screenshot/area-presensi
//
// Peta dasar diganti ubin buatan (tanpa jaringan); lingkaran, pin, dan
// koordinat tetap digambar oleh kode aplikasi. Semua data hanya contoh.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:si_melayur/models/admin_attendance.dart';
import 'package:si_melayur/models/admin_office.dart';
import 'package:si_melayur/screens/admin/admin_shell.dart';
import 'package:si_melayur/screens/admin/office_area_screen.dart';
import 'package:si_melayur/services/device_location.dart';
import 'package:si_melayur/theme/app_theme.dart';
import 'package:si_melayur/widgets/attendance_map_view.dart';

const _enabled = bool.fromEnvironment('SAVE_AREA_SCREENSHOTS');
const _dir = String.fromEnvironment(
  'SCREENSHOT_DIR',
  defaultValue: '../../../dokumen/screenshot/area-presensi',
);
const _iconFont = String.fromEnvironment(
  'MATERIAL_ICONS_FONT',
  defaultValue: 'C:/dev/si-melayur/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
);
const _boundary = ValueKey('screenshot');
const _width = 360.0;
const _pin = LatLng(-7.3285857, 112.729431);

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

/// Ubin peta buatan: latar krem dengan jalan dan blok bangunan sederhana.
Future<List<Uint8List>> _tiles(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final result = <Uint8List>[];
      for (var variant = 0; variant < 4; variant++) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        const size = 256.0;
        canvas.drawRect(
          const Rect.fromLTWH(0, 0, size, size),
          Paint()..color = const Color(0xFFF2EFE9),
        );
        final block = Paint()..color = const Color(0xFFE3DDD3);
        for (var i = 0; i < 4; i++) {
          for (var j = 0; j < 4; j++) {
            if ((i + j + variant) % 3 == 0) continue;
            canvas.drawRect(
              Rect.fromLTWH(14 + i * 62.0, 14 + j * 62.0, 40, 36),
              block,
            );
          }
        }
        final road = Paint()
          ..color = Colors.white
          ..strokeWidth = 10;
        canvas.drawLine(
          Offset(0, 120.0 + variant * 6),
          Offset(size, 132.0 - variant * 4),
          road,
        );
        canvas.drawLine(
          Offset(70.0 + variant * 20, 0),
          Offset(60.0 + variant * 24, size),
          road..strokeWidth = 7,
        );
        if (variant.isEven) {
          canvas.drawRect(
            const Rect.fromLTWH(170, 170, 60, 50),
            Paint()..color = const Color(0xFFCFE6C4),
          );
        }
        final image = await recorder.endRecording().toImage(256, 256);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        result.add(data!.buffer.asUint8List());
      }
      return result;
    }))!;

class _FakeTiles extends TileProvider {
  _FakeTiles(this.images);

  final List<Uint8List> images;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(images[(coordinates.x * 7 + coordinates.y * 3).abs() % 4]);
}

AdminOffice _office({
  LatLng point = _pin,
  int radius = 2,
  String? address = 'Jl. Ahmad Yani No. 152 B, Gayungan, Surabaya',
  String activatedAt = '2026-12-04T01:05:00+00:00',
}) => AdminOffice.fromJson({
  'source': 'database',
  'office': {
    'latitude': point.latitude,
    'longitude': point.longitude,
    'radiusMeters': radius,
    'maxAccuracyMeters': 10,
    'name': 'Kantor Pusat DKP Provinsi Jawa Timur',
    'address': address,
  },
  'activatedAt': activatedAt,
  'activatedBy': 'PJ Presensi',
  'radiusLimits': {'min': 1, 'max': 100},
});

class _Source implements AdminOfficeSource {
  AdminOffice office = _office();

  @override
  Future<AdminOffice> adminOffice() async => office;

  @override
  Future<AdminOffice> activateAdminOffice(OfficeAreaDraft draft) async =>
      office = _office(
        point: draft.point,
        radius: draft.radius,
        address: draft.address,
        activatedAt: '2026-12-07T03:12:00+00:00',
      );
}

class _Roster implements AdminDataSource {
  @override
  Future<AdminRoster> adminRoster(DateTime? date) async =>
      AdminRoster.fromJson({
        'date': '2026-12-07',
        'checkInDeadline': '07:30',
        'summary': {'total': 0},
        'participants': <Object>[],
        'permissionsTracked': false,
      });

  @override
  Future<AdminParticipantDetail> adminDetail(String id, DateTime date) =>
      throw UnimplementedError();

  @override
  Future<Uri> adminExportLink(DateTime date) => throw UnimplementedError();
}

Future<DeviceFix> _locate() async => DeviceFix(
  latitude: _pin.latitude,
  longitude: _pin.longitude,
  accuracy: 6,
  isMocked: false,
  capturedAt: DateTime.now(),
);

void _phone(WidgetTester tester, double height) {
  debugDisableShadows = false;
  tester.view.physicalSize = Size(_width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app(Widget home) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.light(),
  builder: (context, child) => RepaintBoundary(key: _boundary, child: child),
  home: home,
);

/// Beri waktu ubin buatan didekode lalu gambar ulang.
Future<void> _settleTiles(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _save(WidgetTester tester, String name) async {
  await _settleTiles(tester);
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
}

void main() {
  tearDown(() => debugMapTileProvider = null);

  testWidgets('Pengaturan Area Presensi: 4 layar 360 dp', (tester) async {
    await _loadFonts(tester);
    debugMapTileProvider = _FakeTiles(await _tiles(tester));
    final source = _Source();

    // 1. Profil admin dengan baris Pengaturan Area Presensi.
    _phone(tester, 760);
    await tester.pumpWidget(
      _app(
        AdminShell(
          access: const {
            'role': 'admin',
            'name': 'PJ Presensi',
            'email': 'pj.presensi@example.test',
          },
          source: _Roster(),
          officeSource: source,
          locate: _locate,
          onLogout: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await _save(tester, '1-profil-admin');

    // 2. Area Presensi.
    _phone(tester, 860);
    await tester.tap(find.text('Pengaturan Area Presensi'));
    await tester.pumpAndSettle();
    await _save(tester, '2-area-presensi');

    // 3. Ubah Area Presensi: pin digeser, radius 5 m.
    _phone(tester, 960);
    await tester.tap(find.text('Ubah Area Presensi'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('office-address')),
      'Jl. Ahmad Yani No. 152 B (pintu timur), Gayungan, Surabaya 60235',
    );
    await tester.drag(find.byType(FlutterMap), const Offset(-70, 40));
    await tester.enterText(find.byKey(const ValueKey('office-radius')), '5');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _save(tester, '3-ubah-area-presensi');

    // 3b. Isian radius salah.
    await tester.enterText(find.byKey(const ValueKey('office-radius')), '150');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _save(tester, '3b-ubah-radius-salah');
    await tester.enterText(find.byKey(const ValueKey('office-radius')), '5');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    // 4. Tinjau Perubahan.
    _phone(tester, 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tinjau Perubahan'));
    await tester.pumpAndSettle();
    await _save(tester, '4-tinjau-perubahan');

    // 5. Kembali ke Area Presensi setelah diaktifkan.
    await tester.tap(find.text('Aktifkan Area Baru'));
    await tester.pumpAndSettle();
    expect(find.byType(OfficeAreaScreen), findsOneWidget);
    await _save(tester, '5-area-baru-aktif');
    debugDisableShadows = true;
  }, skip: !_enabled);
}
