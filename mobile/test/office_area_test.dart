import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:si_melayur/models/admin_attendance.dart';
import 'package:si_melayur/models/admin_office.dart';
import 'package:si_melayur/screens/admin/admin_shell.dart';
import 'package:si_melayur/screens/admin/office_area_review_screen.dart';
import 'package:si_melayur/screens/admin/office_area_screen.dart';
import 'package:si_melayur/services/device_location.dart';
import 'package:si_melayur/services/laravel_gateway.dart';
import 'package:si_melayur/widgets/attendance_map_view.dart';

// Koordinat dan nama di sini hanya data uji.
const _pin = LatLng(-7.328587, 112.72936);

final _transparentPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

/// Ubin kosong tanpa jaringan.
class _BlankTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_transparentPng);
}

Map<String, dynamic> _officeJson({
  String source = 'database',
  LatLng point = _pin,
  int radius = 2,
  String? address = 'Jl. Ahmad Yani No. 152 B, Surabaya',
  String? activatedAt = '2026-12-07T02:15:00+00:00',
  String? activatedBy = 'PJ Uji',
}) => {
  'source': source,
  'office': {
    'latitude': point.latitude,
    'longitude': point.longitude,
    'radiusMeters': radius,
    'maxAccuracyMeters': 10,
    'name': 'Kantor Pusat DKP Provinsi Jawa Timur',
    'address': address,
  },
  'activatedAt': activatedAt,
  'activatedBy': activatedBy,
  'radiusLimits': {'min': 1, 'max': 100},
};

class _Source implements AdminOfficeSource {
  _Source([AdminOffice? office])
    : office = office ?? AdminOffice.fromJson(_officeJson());

  AdminOffice office;
  final activated = <OfficeAreaDraft>[];
  ServiceFailure? failure;

  @override
  Future<AdminOffice> adminOffice() async => office;

  @override
  Future<AdminOffice> activateAdminOffice(OfficeAreaDraft draft) async {
    if (failure != null) throw failure!;
    activated.add(draft);
    return office = AdminOffice.fromJson(
      _officeJson(
        point: draft.point,
        radius: draft.radius,
        address: draft.address.isEmpty ? null : draft.address,
        activatedAt: '2026-12-07T03:00:00+00:00',
      ),
    );
  }
}

Future<DeviceFix> _noLocation() async =>
    throw const ServiceFailure('Lokasi tidak tersedia di tes.');

void _phone(WidgetTester tester, {double height = 1400}) {
  tester.view.physicalSize = Size(360 * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _openArea(WidgetTester tester, _Source source) async {
  _phone(tester);
  await tester.pumpWidget(
    MaterialApp(
      home: OfficeAreaScreen(source: source, locate: _noLocation),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openEdit(WidgetTester tester, _Source source) async {
  await _openArea(tester, source);
  await tester.tap(find.text('Ubah Area Presensi'));
  await tester.pumpAndSettle();
}

Finder get _reviewButton =>
    find.widgetWithText(FilledButton, 'Tinjau Perubahan');

bool _enabled(WidgetTester tester, Finder button) =>
    tester.widget<FilledButton>(button).onPressed != null;

void main() {
  setUp(() => debugMapTileProvider = _BlankTiles());
  tearDown(() => debugMapTileProvider = null);

  group('model', () {
    test('radius hanya bilangan bulat 1 sampai 100', () {
      for (final bad in ['', '0', '101', '-1', '2.5', 'abc', '1000']) {
        expect(radiusError(bad), 'Isi angka 1 sampai 100.', reason: bad);
      }
      for (final good in ['1', '2', ' 50 ', '100']) {
        expect(radiusError(good), isNull, reason: good);
      }
    });

    test('membaca area dari server dan memakai nama bawaan', () {
      final office = AdminOffice.fromJson(_officeJson());
      expect(office.source, OfficeSource.database);
      expect(office.center, _pin);
      expect(office.radius, 2);
      expect(office.activatedBy, 'PJ Uji');
      expect(officeSummary(office), 'Kantor Pusat · radius 2 m');

      final env = AdminOffice.fromJson({
        'source': 'env',
        'office': {
          'latitude': -7.3,
          'longitude': 112.7,
          'radiusMeters': 2,
          'maxAccuracyMeters': 10,
        },
      });
      expect(env.name, defaultOfficeName);
      expect(env.address, isNull);
      expect(env.activatedAt, isNull);

      final none = AdminOffice.fromJson({'source': 'none', 'office': null});
      expect(none.area, isNull);
      expect(officeSummary(none), 'Area presensi belum disiapkan');
    });

    test('waktu aktif ditulis dalam WIB', () {
      expect(
        formatActivatedAt(DateTime.utc(2026, 12, 7, 2, 15)),
        '7 Desember 2026 pukul 09.15 WIB',
      );
    });
  });

  test('gateway mengirim area baru ke PUT /admin/office', () async {
    late http.Request sent;
    final gateway = LaravelGateway(
      endpoint: Uri.parse('https://presensi.example.test/api/mobile'),
      client: MockClient((request) async {
        sent = request;
        return http.Response(
          jsonEncode(_officeJson(radius: 5)),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    )..useSessionForTesting('a' * 64);

    final office = await gateway.activateAdminOffice(
      const OfficeAreaDraft(
        address: '  Jl. Uji 1  ',
        point: LatLng(-7.32858712345, 112.72936098765),
        radius: 5,
      ),
    );

    expect(sent.method, 'PUT');
    expect(sent.url.path, '/api/mobile/admin/office');
    expect(sent.headers['Authorization'], 'Bearer ${'a' * 64}');
    expect(jsonDecode(sent.body), {
      'address': 'Jl. Uji 1',
      'latitude': -7.3285871,
      'longitude': 112.729361,
      'radiusMeters': 5,
    });
    expect(office.radius, 5);
  });

  testWidgets('layar Area Presensi menampilkan area aktif', (tester) async {
    await _openArea(tester, _Source());

    expect(find.text('Area Presensi'), findsOneWidget);
    expect(find.text('Area yang berlaku untuk peserta'), findsOneWidget);
    expect(find.text('Kantor Pusat DKP Provinsi Jawa Timur'), findsOneWidget);
    expect(find.text('Aktif'), findsOneWidget);
    expect(find.byType(AttendanceMapView), findsOneWidget);
    expect(find.text('Jl. Ahmad Yani No. 152 B, Surabaya'), findsOneWidget);
    expect(find.text('-7.3285870, 112.7293600'), findsOneWidget);
    expect(find.text('2 m dari pin'), findsOneWidget);
    expect(
      find.textContaining(
        'Diaktifkan 7 Desember 2026 pukul 09.15 WIB oleh PJ Uji.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ubah Area Presensi'), findsOneWidget);
  });

  testWidgets('memilih hasil alamat memindahkan pin dan kamera saja', (
    tester,
  ) async {
    const channel = MethodChannel('si_melayur/office_address');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'search');
      expect(call.arguments, 'Jalan Kantor Baru, Surabaya');
      return [
        {'latitude': -7.31, 'longitude': 112.7, 'label': 'Alamat A'},
        {'latitude': -7.32, 'longitude': 112.71, 'label': 'Alamat B'},
      ];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final source = _Source();
    await _openEdit(tester, source);
    await tester.enterText(
      find.byKey(const ValueKey('office-address')),
      'Jalan Kantor Baru, Surabaya',
    );
    await tester.tap(find.text('Cari Alamat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alamat B'));
    await tester.pumpAndSettle();

    final map = tester.widget<FlutterMap>(find.byType(FlutterMap).last);
    expect(map.mapController!.camera.center.latitude, closeTo(-7.32, 0.000001));
    expect(
      map.mapController!.camera.center.longitude,
      closeTo(112.71, 0.000001),
    );
    expect(find.text('-7.3200000, 112.7100000'), findsOneWidget);
    expect(source.activated, isEmpty);
  });

  testWidgets('alamat tanpa hasil mempertahankan posisi pin', (tester) async {
    const channel = MethodChannel('si_melayur/office_address');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => []);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await _openEdit(tester, _Source());
    await tester.tap(find.text('Cari Alamat'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Alamat tidak ditemukan'), findsOneWidget);
    expect(find.text('-7.3285870, 112.7293600'), findsOneWidget);
  });

  testWidgets('radius divalidasi dan Tinjau butuh perubahan', (tester) async {
    await _openEdit(tester, _Source());

    expect(find.text('Ubah Area Presensi'), findsOneWidget);
    expect(
      find.text('Isi 1–100 m. Radius aktif saat ini 2 m.'),
      findsOneWidget,
    );
    // Belum ada perubahan.
    expect(_enabled(tester, _reviewButton), isFalse);

    final radius = find.byKey(const ValueKey('office-radius'));
    for (final bad in ['0', '101', '']) {
      await tester.enterText(radius, bad);
      await tester.pump();
      expect(find.text('Isi angka 1 sampai 100.'), findsOneWidget, reason: bad);
      expect(_enabled(tester, _reviewButton), isFalse, reason: bad);
    }

    await tester.enterText(radius, '5');
    await tester.pump();
    expect(find.text('Isi angka 1 sampai 100.'), findsNothing);
    expect(_enabled(tester, _reviewButton), isTrue);

    // Tombol −/+ tetap di dalam batas.
    await tester.enterText(radius, '100');
    await tester.tap(find.byTooltip('Tambah radius'));
    await tester.pump();
    expect(find.text('100'), findsOneWidget);
    await tester.enterText(radius, '1');
    await tester.tap(find.byTooltip('Kurangi radius'));
    await tester.pump();
    expect(tester.widget<TextField>(radius).controller!.text, '1');
  });

  testWidgets('bar Tinjau naik di atas papan ketik', (tester) async {
    await _openEdit(tester, _Source());
    tester.view.physicalSize = const Size(360 * 2, 740 * 2);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2);
    addTearDown(tester.view.resetViewInsets);
    final radius = find.byKey(const ValueKey('office-radius'));
    await tester.showKeyboard(radius);
    await tester.pumpAndSettle();

    // 740 dp layar − 300 dp papan ketik.
    expect(tester.getBottomLeft(_reviewButton).dy, lessThanOrEqualTo(440));
    expect(
      find.text('Area aktif belum berubah sampai Anda mengaktifkan.'),
      findsOneWidget,
    );
    // Kolom radius yang sedang diisi tergulir ke area yang terlihat.
    final top = tester
        .getTopLeft(
          find.text('Area aktif belum berubah sampai Anda mengaktifkan.'),
        )
        .dy;
    expect(tester.getBottomLeft(radius).dy, lessThanOrEqualTo(top));
  });

  testWidgets('menggeser peta memindahkan pin baru', (tester) async {
    await _openEdit(tester, _Source());

    expect(find.text('Sama dengan pin aktif'), findsOneWidget);
    await tester.drag(find.byType(FlutterMap), const Offset(-60, 0));
    await tester.pumpAndSettle();

    expect(find.text('Sama dengan pin aktif'), findsNothing);
    expect(find.textContaining('m dari pin aktif'), findsOneWidget);
    expect(find.text('-7.3285870, 112.7293600'), findsNothing);
    expect(_enabled(tester, _reviewButton), isTrue);
  });

  testWidgets('tinjau menampilkan perbandingan lalu mengaktifkan area', (
    tester,
  ) async {
    final source = _Source();
    await _openEdit(tester, source);

    await tester.enterText(
      find.byKey(const ValueKey('office-address')),
      'Jl. Ahmad Yani No. 152 B, Gayungan, Surabaya, Jawa Timur 60235',
    );
    await tester.drag(find.byType(FlutterMap), const Offset(-60, 0));
    await tester.enterText(find.byKey(const ValueKey('office-radius')), '5');
    await tester.pumpAndSettle();
    await tester.tap(_reviewButton);
    await tester.pumpAndSettle();

    expect(find.byType(OfficeAreaReviewScreen), findsOneWidget);
    expect(find.text('Tinjau Perubahan'), findsOneWidget);
    expect(find.text('Saat ini'), findsWidgets);
    expect(find.text('Baru'), findsWidgets);
    expect(find.text('Diperbarui'), findsNWidgets(2));
    expect(find.textContaining('Bergeser '), findsOneWidget);
    expect(find.text('2 m → 5 m'), findsOneWidget);
    expect(
      find.text(
        'Jl. Ahmad Yani No. 152 B, Gayungan, Surabaya, Jawa Timur 60235',
      ),
      findsOneWidget,
    );
    expect(source.activated, isEmpty);

    await tester.tap(find.text('Aktifkan Area Baru'));
    await tester.pumpAndSettle();

    expect(source.activated, hasLength(1));
    final draft = source.activated.single;
    expect(draft.radius, 5);
    expect(draft.address, startsWith('Jl. Ahmad Yani No. 152 B, Gayungan'));
    expect(draft.point, isNot(_pin));

    // Kembali ke layar Area Presensi dengan area baru.
    expect(find.byType(OfficeAreaReviewScreen), findsNothing);
    expect(find.text('Area Presensi'), findsOneWidget);
    expect(
      find.text('Area baru aktif. Presensi berikutnya memakai titik ini.'),
      findsOneWidget,
    );
    expect(find.text('5 m dari pin'), findsOneWidget);
  });

  testWidgets('galat server tetap di layar Tinjau', (tester) async {
    final source = _Source()
      ..failure = const ServiceFailure('Isi radius 1 sampai 100 meter.');
    await _openEdit(tester, source);
    await tester.enterText(find.byKey(const ValueKey('office-radius')), '3');
    await tester.pump();
    await tester.tap(_reviewButton);
    await tester.pumpAndSettle();
    expect(find.text('Tidak berubah'), findsNWidgets(2));
    expect(find.text('2 m → 3 m'), findsOneWidget);

    await tester.tap(find.text('Aktifkan Area Baru'));
    await tester.pumpAndSettle();
    expect(find.byType(OfficeAreaReviewScreen), findsOneWidget);
    expect(find.text('Isi radius 1 sampai 100 meter.'), findsOneWidget);

    await tester.tap(find.text('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah Area Presensi'), findsOneWidget);
  });

  testWidgets('Profil admin membuka Pengaturan Area Presensi', (tester) async {
    _phone(tester, height: 900);
    await tester.pumpWidget(
      MaterialApp(
        home: AdminShell(
          access: const {
            'role': 'admin',
            'name': 'PJ Uji',
            'email': 'pj@example.test',
          },
          source: _EmptyRoster(),
          officeSource: _Source(),
          locate: _noLocation,
          onLogout: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan Area Presensi'), findsOneWidget);
    expect(find.text('Kantor Pusat · radius 2 m'), findsOneWidget);

    await tester.tap(find.text('Pengaturan Area Presensi'));
    await tester.pumpAndSettle();
    expect(find.text('Area yang berlaku untuk peserta'), findsOneWidget);
  });
}

class _EmptyRoster implements AdminDataSource {
  @override
  Future<AdminRoster> adminRoster(DateTime? date) async =>
      AdminRoster.fromJson({
        'date': '2026-12-07',
        'checkInDeadline': '07:30',
        'summary': {
          'total': 0,
          'checkedIn': 0,
          'onTime': 0,
          'late': 0,
          'notCheckedIn': 0,
          'permission': 0,
        },
        'participants': <Map<String, dynamic>>[],
        'permissionsTracked': false,
      });

  @override
  Future<AdminParticipantDetail> adminDetail(String id, DateTime date) =>
      throw UnimplementedError();

  @override
  Future<Uri> adminExportLink(DateTime date) => throw UnimplementedError();
}
