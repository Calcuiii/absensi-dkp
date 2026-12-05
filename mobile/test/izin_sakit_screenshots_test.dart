// Pratinjau layar izin/sakit. Tidak berjalan pada `flutter test` biasa.
//
// flutter test test/izin_sakit_screenshots_test.dart \
//   --dart-define=SAVE_IZIN_SCREENSHOTS=true \
//   --dart-define=SCREENSHOT_DIR=../../dokumen/screenshot/izin-sakit
//
// Semua data hanya contoh (@example.test), bukan data server.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/models/admin_attendance.dart';
import 'package:si_melayur/models/leave.dart';
import 'package:si_melayur/screens/admin/admin_shell.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/screens/participant/leave_form_screen.dart';
import 'package:si_melayur/theme/app_theme.dart';
import 'package:si_melayur/widgets/glass_widgets.dart';

const _enabled = bool.fromEnvironment('SAVE_IZIN_SCREENSHOTS');
const _dir = String.fromEnvironment(
  'SCREENSHOT_DIR',
  defaultValue: '../../dokumen/screenshot/izin-sakit',
);
const _iconFont = String.fromEnvironment(
  'MATERIAL_ICONS_FONT',
  defaultValue: 'C:/dev/si-melayur/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
);
const _boundary = ValueKey('screenshot');
const _width = 390.0;
final _now = DateTime.utc(2026, 12, 5, 3, 24);
final _today = DateTime(2026, 12, 5);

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

/// Gambar contoh "surat dokter" (kertas dengan garis), dibuat di tes.
Future<Uint8List> _letter(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(300, 400);
      canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
      canvas.drawRect(
        const Rect.fromLTWH(24, 28, 150, 16),
        Paint()..color = const Color(0xFF2456C7),
      );
      final line = Paint()..color = const Color(0xFFDCE3EE);
      for (var y = 70.0; y < 330; y += 22) {
        canvas.drawRect(Rect.fromLTWH(24, y, y % 3 == 0 ? 180 : 250, 8), line);
      }
      canvas.drawCircle(
        const Offset(230, 350),
        26,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFF5A8BEA),
      );
      final image = await recorder.endRecording().toImage(300, 400);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    }))!;

Future<void> _precache(WidgetTester tester, Uint8List bytes) =>
    tester.runAsync(() async {
      final element = tester.element(find.byKey(_boundary));
      await precacheImage(MemoryImage(bytes), element);
    });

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

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

LeaveRequest _leave(
  String id,
  LeaveType type,
  DateTime start, {
  DateTime? end,
  String reason = '',
  String note = '',
  String? mime,
  bool seen = false,
  String name = '',
}) => LeaveRequest(
  id: id,
  type: type,
  startDate: start,
  endDate: end ?? start,
  reason: reason,
  note: note,
  attachmentMime: mime,
  seen: seen,
  name: name,
);

Future<void> _history(WidgetTester tester, {double height = 1100}) async {
  _phone(tester, height);
  await tester.pumpWidget(
    _app(
      ConnectedDashboard(
        access: const {
          'name': 'Tazkiyah Peserta',
          'email': 'peserta@example.test',
          'role': 'participant',
        },
        office: const {
          'latitude': -7.328587,
          'longitude': 112.72936,
          'radiusMeters': 100,
        },
        records: const [
          {
            'date': '2026-12-04',
            'checkIn': {'at': '2026-12-04T00:48:00Z'},
            'checkOut': {'at': '2026-12-04T09:05:00Z'},
          },
          {
            'date': '2026-12-02',
            'checkIn': {'at': '2026-12-02T00:22:00Z'},
            'checkOut': {'at': '2026-12-02T09:02:00Z'},
          },
          {
            'date': '2026-11-30',
            'checkIn': {'at': '2026-11-30T00:18:00Z'},
            'checkOut': {'at': '2026-11-30T09:10:00Z'},
          },
        ],
        leaves: [
          _leave(
            '2',
            LeaveType.permit,
            DateTime(2026, 12, 7),
            reason: 'Urusan kampus',
            note: 'Ujian tengah semester',
          ),
          _leave(
            '1',
            LeaveType.sick,
            DateTime(2026, 12, 3),
            reason: 'Demam',
            note: 'Istirahat di rumah',
            mime: 'image/jpeg',
            seen: true,
          ),
        ],
        onSubmitLeave: (draft) async => throw UnimplementedError(),
        historyLoaded: true,
        busy: false,
        now: _now,
        onRefresh: () {},
        onCheckIn: () {},
        onCheckOut: () {},
        onLogout: () {},
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Riwayat'));
  await tester.pumpAndSettle();
}

class _FakeAdmin implements AdminDataSource, LeaveAdminSource {
  _FakeAdmin(this.letter);

  final Uint8List letter;

  @override
  Future<AdminRoster> adminRoster(DateTime? date) async =>
      AdminRoster.fromJson({
        'date': '2026-12-05',
        'checkInDeadline': '07:30',
        'permissionsTracked': true,
        'summary': {
          'total': 5,
          'checkedIn': 3,
          'onTime': 2,
          'late': 1,
          'notCheckedIn': 0,
          'permission': 2,
        },
        'participants': [
          for (final (id, name, status, at) in const [
            ('1', 'Tazkiyah Arrosyidah', 'permission', null),
            ('2', 'Rizky Pratama', 'permission', null),
            ('3', 'Ayu Lestari', 'onTime', '2026-12-05T00:12:00Z'),
            ('4', 'Bima Saputra', 'onTime', '2026-12-05T00:25:00Z'),
            ('5', 'Dewi Anggraini', 'late', '2026-12-05T00:41:00Z'),
          ])
            {
              'id': id,
              'name': name,
              'email': 'peserta$id@example.test',
              'institution': 'Universitas Contoh',
              'activity': 'Magang',
              'status': status,
              'checkIn': at == null ? null : {'at': at},
            },
        ],
      });

  @override
  Future<AdminParticipantDetail> adminDetail(String id, DateTime date) =>
      throw UnimplementedError();

  @override
  Future<Uri> adminExportLink(DateTime date) => throw UnimplementedError();

  @override
  Future<LeaveDay> adminLeave(DateTime date) async => LeaveDay(
    date: _today,
    requests: [
      _leave(
        '1',
        LeaveType.sick,
        _today,
        reason: 'Demam',
        note: 'Demam sejak semalam, istirahat di rumah.',
        mime: 'image/png',
        name: 'Tazkiyah Arrosyidah',
      ),
      _leave(
        '2',
        LeaveType.permit,
        _today,
        end: DateTime(2026, 12, 6),
        reason: 'Urusan kampus',
        note: 'Ujian di kampus',
        name: 'Rizky Pratama',
        seen: true,
      ),
    ],
  );

  @override
  Future<LeaveAttachment> leaveAttachment(String id) async =>
      LeaveAttachment(bytes: letter, mime: 'image/png');

  @override
  Future<Uri> leaveDownloadLink(String id) async =>
      Uri.parse('https://office.test/unduh');

  @override
  Future<LeaveRequest> markLeaveSeen(String id) async =>
      _leave(id, LeaveType.sick, _today, seen: true);
}

void main() {
  testWidgets('01 riwayat dengan izin/sakit', (tester) async {
    await _loadFonts(tester);
    await _history(tester);
    await _save(tester, '01-riwayat');
  }, skip: !_enabled);

  testWidgets('02 riwayat filter sakit', (tester) async {
    await _loadFonts(tester);
    await _history(tester, height: 844);
    final pill = find.widgetWithText(FilterPill, 'Sakit');
    await _tapVisible(tester, pill);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    await _save(tester, '02-riwayat-filter-sakit');
  }, skip: !_enabled);

  Future<void> form(WidgetTester tester, {double height = 844}) async {
    _phone(tester, height);
    final letter = await _letter(tester);
    await tester.pumpWidget(
      _app(
        LeaveFormScreen(
          today: _today,
          firstName: 'Tazkiyah',
          pickProof: (_) async =>
              PickedProof(bytes: letter, name: 'surat-dokter.jpg'),
          onSubmit: (draft) async => _leave(
            '3',
            draft.type,
            draft.startDate,
            end: draft.endDate,
            reason: draft.reason,
            mime: draft.attachment == null ? null : 'image/jpeg',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _precache(tester, letter);
  }

  testWidgets('03 formulir kosong', (tester) async {
    await _loadFonts(tester);
    await form(tester);
    await _save(tester, '03-formulir-kosong');
  }, skip: !_enabled);

  Future<void> fill(WidgetTester tester) async {
    await _tapVisible(tester, find.text('Demam'));
    await tester.enterText(
      find.byKey(const ValueKey('leave-note')),
      'Sejak semalam, istirahat di rumah.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Tambah foto'));
    await tester.tap(find.text('Ambil foto'));
    await tester.pumpAndSettle();
  }

  testWidgets('04 formulir terisi', (tester) async {
    await _loadFonts(tester);
    await form(tester, height: 900);
    await fill(tester);
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
    await _save(tester, '04-formulir-terisi');
  }, skip: !_enabled);

  testWidgets('05 sakit tanpa bukti ditolak', (tester) async {
    await _loadFonts(tester);
    await form(tester);
    await _tapVisible(tester, find.text('Demam'));
    await _tapVisible(tester, find.byKey(const ValueKey('leave-submit')));
    await _save(tester, '05-sakit-tanpa-bukti');
  }, skip: !_enabled);

  testWidgets('06 pengajuan terkirim', (tester) async {
    await _loadFonts(tester);
    await form(tester);
    await fill(tester);
    await _tapVisible(tester, find.byKey(const ValueKey('leave-submit')));
    await _save(tester, '06-terkirim');
  }, skip: !_enabled);

  Future<void> admin(WidgetTester tester, {double height = 1000}) async {
    _phone(tester, height);
    final letter = await _letter(tester);
    await tester.pumpWidget(
      _app(
        AdminShell(
          access: const {'name': 'PJ Uji', 'email': 'pj@example.test'},
          source: _FakeAdmin(letter),
          onLogout: () {},
          openLink: (_) async => true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _precache(tester, letter);
    await tester.tap(find.text('Data Presensi').last);
    await tester.pumpAndSettle();
  }

  testWidgets('07 admin data presensi dengan izin/sakit', (tester) async {
    await _loadFonts(tester);
    await admin(tester);
    await tester.drag(find.byType(ListView).last, const Offset(0, -250));
    await tester.pumpAndSettle();
    await _save(tester, '07-admin-daftar');
  }, skip: !_enabled);

  testWidgets('08 admin detail izin/sakit', (tester) async {
    await _loadFonts(tester);
    await admin(tester);
    await _tapVisible(tester, find.byKey(const ValueKey('admin-leave-1')));
    await _save(tester, '08-admin-detail');
  }, skip: !_enabled);
}
