// Pratinjau Beranda dengan "Tugas hari ini". Tidak berjalan pada
// `flutter test` biasa.
//
// flutter test test/beranda_tugas_screenshots_test.dart \
//   --dart-define=SAVE_BERANDA_SCREENSHOTS=true \
//   --dart-define=SCREENSHOT_DIR=../../dokumen/screenshot/beranda-tugas-v3
//
// Data hanya contoh untuk pratinjau, bukan data server.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/daily_tasks.dart';
import 'package:si_melayur/services/device_location.dart';
import 'package:si_melayur/theme/app_theme.dart';

const _enabled = bool.fromEnvironment('SAVE_BERANDA_SCREENSHOTS');
const _dir = String.fromEnvironment(
  'SCREENSHOT_DIR',
  defaultValue: '../../dokumen/screenshot/beranda-tugas-v3',
);
const _iconFont = String.fromEnvironment(
  'MATERIAL_ICONS_FONT',
  defaultValue: 'C:/dev/si-melayur/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
);
const _boundary = ValueKey('screenshot');
const _width = int.fromEnvironment('SCREEN_WIDTH', defaultValue: 390);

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

Future<MemoryTaskStore> _pump(
  WidgetTester tester, {
  double height = 844,
  bool withTasks = true,
  bool late = true,
  List<Map<String, dynamic>> history = const [],
}) async {
  debugDisableShadows = false;
  tester.view.physicalSize = Size(_width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final store = MemoryTaskStore();
  if (withTasks) {
    final list = DailyTaskList(
      store,
      account: 'peserta@example.test',
      day: '2026-12-05',
    );
    await tester.runAsync(() async {
      await list.add('Rapat tim', time: '13.00');
      await list.add('Kirim laporan harian ke PJ', time: '15.00');
      await list.add('Dokumentasi kegiatan lapangan');
      final done = await list.add('Isi logbook kemarin');
      await list.setDone(done!.id, true);
    });
  }
  final now = DateTime.utc(2026, 12, 5, 3, 24);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (context, child) =>
          RepaintBoundary(key: _boundary, child: child),
      home: ConnectedDashboard(
        access: const {
          'name': 'Tazkiyah Peserta',
          'email': 'peserta@example.test',
          'role': 'participant',
        },
        office: const {
          'latitude': -7.328587,
          'longitude': 112.72936,
          'radiusMeters': 100,
          'maxAccuracyMeters': 20,
        },
        records: [
          {
            'date': '2026-12-05',
            'checkIn': {
              'at': late ? '2026-12-05T00:48:00Z' : '2026-12-05T00:21:00Z',
            },
          },
          ...history,
        ],
        historyLoaded: true,
        busy: false,
        now: now,
        lastFix: DeviceFix(
          latitude: -7.32898,
          longitude: 112.72960,
          accuracy: 8,
          isMocked: false,
          capturedAt: DateTime.now(),
        ),
        taskStore: store,
        onRefresh: () {},
        onCheckIn: () {},
        onCheckOut: () {},
        onLogout: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
  return store;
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

void main() {
  testWidgets('01 beranda layar pertama (terlambat)', (tester) async {
    await _loadFonts(tester);
    await _pump(tester);
    await _save(tester, '01-beranda-atas');
  }, skip: !_enabled);

  testWidgets('02 beranda utuh sampai tugas', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, height: 1500);
    await _save(tester, '02-beranda-utuh');
  }, skip: !_enabled);

  testWidgets('03 cincin selesai digeser', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, height: 1500);
    await tester.tap(find.byTooltip('Tugas selesai berikutnya'));
    await tester.pumpAndSettle();
    await _save(tester, '03-cincin-geser');
  }, skip: !_enabled);

  testWidgets('04 menulis tugas baru', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, height: 1500);
    await tester.enterText(find.byType(TextField), 'Rapat koordinasi');
    await tester.pumpAndSettle();
    await _save(tester, '04-tulis-tugas');
  }, skip: !_enabled);

  testWidgets('05 setelah dicentang', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, height: 1500);
    final row = find
        .ancestor(of: find.text('Rapat tim'), matching: find.byType(Row))
        .last;
    await tester.tap(
      find.descendant(of: row, matching: find.byType(InkWell)).first,
    );
    await tester.pumpAndSettle();
    await _save(tester, '05-dicentang');
  }, skip: !_enabled);

  testWidgets('06 tepat waktu, tanpa tugas pribadi', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, height: 1100, withTasks: false, late: false);
    await _save(tester, '06-tepat-waktu-kosong');
  }, skip: !_enabled);

  testWidgets('07 cincin sedang digeser', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, height: 1500);
    final clip = find.byKey(const ValueKey('done-ring-clip'));
    final gesture = await tester.startGesture(tester.getCenter(clip));
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(-22, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _save(tester, '07-cincin-sedang-digeser-$_width');
    await gesture.up();
    await tester.pumpAndSettle();
  }, skip: !_enabled);

  testWidgets('08 riwayat tanpa belum pulang', (tester) async {
    await _loadFonts(tester);
    await _pump(
      tester,
      height: 1200,
      history: const [
        {
          'date': '2026-12-04',
          'checkIn': {'at': '2026-12-04T00:22:00Z'},
        },
        {
          'date': '2026-12-03',
          'checkIn': {'at': '2026-12-03T00:18:00Z'},
          'checkOut': {'at': '2026-12-03T09:02:00Z'},
        },
        {
          'date': '2026-12-02',
          'checkIn': {'at': '2026-12-02T00:25:00Z'},
          'checkOut': {'at': '2026-12-02T09:10:00Z'},
        },
      ],
    );
    await tester.tap(find.byTooltip('Riwayat'));
    await tester.pumpAndSettle();
    await _save(tester, '08-riwayat');
  }, skip: !_enabled);
}
