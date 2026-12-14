// Pratinjau layar pengingat presensi. Tidak berjalan pada `flutter test` biasa.
//
// flutter test test/push_notifikasi_screenshots_test.dart \
//   --dart-define=SAVE_NOTIF_SCREENSHOTS=true \
//   --dart-define=SCREENSHOT_DIR=../../dokumen/screenshot/push-notifikasi
//
// Semua data hanya contoh (@example.test), bukan data server.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/attendance_reminders.dart';
import 'package:si_melayur/services/daily_tasks.dart';
import 'package:si_melayur/services/reminder_notifications.dart';
import 'package:si_melayur/theme/app_theme.dart';

const _enabled = bool.fromEnvironment('SAVE_NOTIF_SCREENSHOTS');
const _dir = String.fromEnvironment(
  'SCREENSHOT_DIR',
  defaultValue: '../../dokumen/screenshot/push-notifikasi',
);
const _iconFont = String.fromEnvironment(
  'MATERIAL_ICONS_FONT',
  defaultValue: 'C:/dev/si-melayur/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
);
const _boundary = ValueKey('screenshot');
const _width = 390.0;

/// Selasa 15 Desember 2026, 16.30 WIB.
final _now = DateTime.utc(2026, 12, 15, 9, 30);

class _Scheduler implements ReminderScheduler {
  _Scheduler(this.granted);
  bool granted;

  @override
  bool get available => true;
  @override
  Future<void> init(VoidCallback onOpen) async {}
  @override
  Future<bool> permitted() async => granted;
  @override
  Future<bool> requestPermission() async => granted = true;
  @override
  Future<void> replaceAll(List<AttendanceReminder> reminders) async {}
  @override
  Future<void> cancel(int id) async {}
}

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

void _phone(WidgetTester tester, [double height = 844]) {
  debugDisableShadows = false;
  tester.view.physicalSize = Size(_width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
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

Map<String, dynamic> _sample(int day, int hour, int minute) => {
  'at': DateTime.utc(2026, 12, day, hour - 7, minute).toIso8601String(),
};

final _records = [
  {'date': '2026-12-14', 'checkIn': _sample(14, 7, 48)},
  {'date': '2026-12-15', 'checkIn': _sample(15, 7, 5)},
];

Future<ReminderController> _pump(
  WidgetTester tester, {
  bool granted = true,
  bool asked = true,
  double height = 844,
  DateTime? at,
}) async {
  final time = at ?? _now;
  _phone(tester, height);
  final store = MemoryTaskStore();
  if (asked) {
    store.values[ReminderSettings.storageKey] = const ReminderSettings(
      asked: true,
    ).encode();
  }
  final c = ReminderController(
    scheduler: _Scheduler(granted),
    store: store,
    clock: () => time,
  );
  await c.sync(ReminderContext(records: _records));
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
          'institution': 'Universitas Contoh',
          'startDate': '2026-10-15',
          'endDate': '2027-01-15',
        },
        office: const {
          'latitude': -7.328587,
          'longitude': 112.72936,
          'radiusMeters': 100,
        },
        records: _records,
        historyLoaded: true,
        busy: false,
        now: time,
        taskStore: MemoryTaskStore(),
        onRefresh: () {},
        onCheckIn: () {},
        onCheckOut: () {},
        onLogout: () {},
        reminders: c,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  testWidgets('01 beranda dengan lonceng', (tester) async {
    await _loadFonts(tester);
    await _pump(tester);
    await _save(tester, '01-beranda-lonceng');
  }, skip: !_enabled);

  testWidgets('02 lembar ajakan', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, granted: false, asked: false);
    expect(find.text('Aktifkan pengingat presensi?'), findsOneWidget);
    await _save(tester, '02-ajakan-aktifkan');
  }, skip: !_enabled);

  testWidgets('03 daftar notifikasi', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, height: 1000);
    await tester.tap(find.byKey(const ValueKey('notif-bell')));
    await tester.pumpAndSettle();
    await _save(tester, '03-daftar-notifikasi');
  }, skip: !_enabled);

  testWidgets('04 pengaturan notifikasi', (tester) async {
    await _loadFonts(tester);
    await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('notif-bell')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('notif-open-settings')));
    await tester.pumpAndSettle();
    await _save(tester, '04-pengaturan-notifikasi');
  }, skip: !_enabled);

  testWidgets('05 pengaturan tanpa izin HP', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, granted: false);
    await tester.tap(find.byKey(const ValueKey('notif-bell')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('notif-open-settings')));
    await tester.pumpAndSettle();
    await _save(tester, '05-pengaturan-izin-hp-mati');
  }, skip: !_enabled);

  testWidgets('06 profil', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, height: 1200);
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    await _save(tester, '06-profil-pengaturan');
  }, skip: !_enabled);

  testWidgets('07 kartu di dalam aplikasi', (tester) async {
    await _loadFonts(tester);
    await _pump(tester, at: DateTime.utc(2026, 12, 16, 0, 30, 30));
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    await _save(tester, '07-kartu-dalam-aplikasi');
  }, skip: !_enabled);
}
