import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:si_melayur/screens/common/connected_home.dart';
import 'package:si_melayur/screens/participant/location_screen.dart';
import 'package:si_melayur/services/device_location.dart';
import 'package:si_melayur/services/geofence.dart';
import 'package:si_melayur/services/laravel_gateway.dart';
import 'package:si_melayur/theme/app_theme.dart';
import 'package:si_melayur/widgets/glass_widgets.dart';

// Koordinat uji, bukan titik resmi DKP.
const _lat = -7.328587;
const _lng = 112.72936;
const _center = LatLng(_lat, _lng);
const _area = OfficeArea(
  center: _center,
  radiusMeters: 2,
  maxAccuracyMeters: 10,
);

double _deg(double rad) => rad * 180 / math.pi;

/// Titik sejauh [meters] ke utara (haversine persis), sama dengan tes Laravel.
LatLng _north(double meters) =>
    LatLng(_lat + _deg(meters / earthRadiusMeters), _lng);

LatLng _east(double meters) {
  final c = meters / earthRadiusMeters;
  final dLng = 2 * math.asin(math.sin(c / 2) / math.cos(_lat * math.pi / 180));
  return LatLng(_lat, _lng + _deg(dLng));
}

DeviceFix _fix(LatLng point, {double accuracy = 5, bool mocked = false}) =>
    DeviceFix(
      latitude: point.latitude,
      longitude: point.longitude,
      accuracy: accuracy,
      isMocked: mocked,
      capturedAt: DateTime.now(),
    );

GeofenceState _state(DeviceFix fix) => evaluateGeofence(_area, fix).state;

void main() {
  group('Review: usang, izin, stream', reviewTests);
  group('Aturan geofence 2 m (sama dengan server)', () {
    test('haversine tidak membulatkan jarak', () {
      expect(haversineMeters(_north(2), _center), closeTo(2, 1e-6));
      expect(haversineMeters(_east(1.99), _center), closeTo(1.99, 1e-6));
      expect(_fix(_north(1.5)).distanceTo(_center), closeTo(1.5, 1e-6));
    });

    test('di dalam, tepat di batas, dan di luar', () {
      expect(_state(_fix(_north(1))), GeofenceState.inside);
      expect(_state(_fix(_north(2))), GeofenceState.inside);
      expect(_state(_fix(_east(2))), GeofenceState.inside);
      expect(_state(_fix(_north(2.01))), GeofenceState.outside);
      expect(_state(_fix(_east(2.01))), GeofenceState.outside);
      expect(_state(_fix(_north(2.5))), GeofenceState.outside);
      expect(_state(_fix(_north(500))), GeofenceState.outside);
    });

    test('akurasi kurang menunggu, bukan "di luar area"', () {
      expect(_state(_fix(_north(1), accuracy: 10)), GeofenceState.inside);
      expect(
        _state(_fix(_north(1), accuracy: 10.5)),
        GeofenceState.waitingAccuracy,
      );
      expect(
        _state(_fix(_north(30), accuracy: 40)),
        GeofenceState.waitingAccuracy,
      );
      expect(_state(_fix(_north(1), mocked: true)), GeofenceState.mocked);
    });

    test('pesan sama formatnya dengan pesan server', () {
      String? problem(DeviceFix fix) =>
          geofenceProblem(_area, evaluateGeofence(_area, fix));
      expect(
        problem(_fix(_north(2.5))),
        'Di luar area presensi (2,5 m dari titik pusat, radius 2 m).',
      );
      expect(
        problem(_fix(_north(1), accuracy: 10.5)),
        'Menunggu GPS lebih akurat (±11 m, batas ±10 m). '
        'Tetap di area terbuka lalu coba lagi.',
      );
      expect(problem(_fix(_north(1))), isNull);
      expect(formatMeters(2), '2');
      expect(formatMeters(2.01), '2,01');
      expect(formatMeters(123.4), '123');
    });

    test('office dari server menjadi satu sumber radius dan akurasi', () {
      final area = OfficeArea.fromJson({
        'latitude': _lat,
        'longitude': _lng,
        'radiusMeters': 2,
        'maxAccuracyMeters': 10,
      })!;
      expect(area.radiusMeters, 2);
      expect(area.maxAccuracyMeters, 10);
      expect(OfficeArea.fromJson({'latitude': _lat}), isNull);
    });
  });

  group('acquireFix', () {
    test('menunggu bacaan yang cukup akurat', () async {
      final fix = await acquireFix(
        () => Stream.fromIterable([
          _fix(_north(1), accuracy: 25),
          _fix(_north(1), accuracy: 8),
          _fix(_north(1), accuracy: 3),
        ]),
        _area,
      );
      expect(fix.accuracy, 8);
    });

    test('waktu habis mengembalikan bacaan terakhir', () async {
      {
        final controller = StreamController<DeviceFix>();
        final result = acquireFix(
          () => controller.stream,
          _area,
          timeout: const Duration(milliseconds: 50),
        );
        controller.add(_fix(_north(1), accuracy: 25));
        final fix = await result;
        expect(fix.accuracy, 25);
        await controller.close();
      }
    });

    test('tanpa bacaan sama sekali menjadi timeout', () async {
      final controller = StreamController<DeviceFix>();
      await expectLater(
        acquireFix(
          () => controller.stream,
          _area,
          timeout: const Duration(milliseconds: 20),
        ),
        throwsA(isA<TimeoutException>()),
      );
      await controller.close();
    });
  });

  testWidgets('Layar Lokasi menunggu akurasi lalu mengaktifkan tombol', (
    tester,
  ) async {
    final controller = StreamController<DeviceFix>();
    addTearDown(controller.close);
    var actions = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LocationScreen(
                      office: _center,
                      radiusMeters: 2,
                      maxAccuracyMeters: 10,
                      locate: () => throw UnimplementedError(),
                      watch: () => controller.stream,
                      actionLabel: 'Presensi Masuk',
                      onAction: () => actions++,
                    ),
                  ),
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    PillButton button() => tester.widget<PillButton>(find.byType(PillButton));

    controller.add(_fix(_north(1), accuracy: 24.2));
    await tester.pump();
    expect(find.text('Menunggu GPS lebih akurat (±25 m)'), findsOneWidget);
    expect(button().onPressed, isNull);

    controller.add(_fix(_north(2.5), accuracy: 4));
    await tester.pump();
    expect(find.text('Kamu di luar area'), findsOneWidget);
    expect(find.text('2,5 m'), findsOneWidget);
    expect(button().onPressed, isNull);

    controller.add(_fix(_north(1.2), accuracy: 4));
    await tester.pump();
    expect(find.text('Kamu di dalam area'), findsOneWidget);
    expect(find.text('1,2 m'), findsOneWidget);
    expect(button().onPressed, isNotNull);
    // Ketukan saja tidak mengirim; harus digeser sampai ujung.
    await tester.tap(find.byType(PillButton));
    await tester.pump(const Duration(milliseconds: 600));
    expect(actions, 0);
    await tester.drag(find.byType(PillButton), const Offset(600, 0));
    await tester.pump(const Duration(milliseconds: 400));
    expect(actions, 1);
  });

  testWidgets('Presensi tidak dikirim bila GPS belum akurat atau di luar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gateway = _ParticipantGateway();
    var fixes = [_fix(_north(1), accuracy: 30)];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ConnectedHome(
          gateway: gateway,
          watchLocation: () => Stream.fromIterable(fixes),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Masuk dengan Google'));
    await tester.tap(find.text('Masuk dengan Google'));
    await tester.pumpAndSettle();

    Future<void> press() async {
      final target = find.text('Presensi Masuk');
      await tester.scrollUntilVisible(
        target,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(PillButton).first, const Offset(600, 0));
      await tester.pumpAndSettle();
    }

    await press();
    expect(gateway.sent, isEmpty);
    expect(
      find.textContaining('Menunggu GPS lebih akurat (±30 m'),
      findsWidgets,
    );

    fixes = [_fix(_north(2.01), accuracy: 3)];
    await press();
    expect(gateway.sent, isEmpty);
    expect(find.textContaining('Di luar area presensi (2,01 m'), findsWidgets);

    fixes = [_fix(_north(30), accuracy: 30), _fix(_north(2), accuracy: 6)];
    await press();
    expect(gateway.sent.single['accuracy'], 6);
    expect(gateway.sent.single['stage'], 'checkIn');
  });
}

class _ParticipantGateway extends LaravelGateway {
  final sent = <Map<String, dynamic>>[];

  @override
  Future<Map<String, dynamic>> signIn() async => {
    'role': 'participant',
    'name': 'Peserta Uji',
    'email': 'peserta@example.test',
  };

  @override
  Future<Map<String, dynamic>> loadAttendance() async => {
    // Jaga waktu uji di dalam jam masuk agar yang diuji benar-benar GPS.
    'serverTime': '2026-12-03T07:20:00+07:00',
    'records': <Object>[],
    'office': {
      'latitude': _lat,
      'longitude': _lng,
      'radiusMeters': 2,
      'maxAccuracyMeters': 10,
    },
  };

  @override
  Future<Map<String, dynamic>> recordAttendance(
    Map<String, dynamic> data,
  ) async {
    sent.add(data);
    return {
      'date': '2026-12-03',
      'checkIn': {'at': '2026-12-03T00:20:00Z'},
    };
  }
}

/// Membuka layar Lokasi dengan aliran GPS dan jam yang bisa dikendalikan tes.
Future<PillButton Function()> _openLocation(
  WidgetTester tester,
  StreamController<DeviceFix> controller, {
  required DateTime Function() now,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: LocationScreen(
        office: _center,
        radiusMeters: 2,
        maxAccuracyMeters: 10,
        locate: () => throw UnimplementedError(),
        watch: () => controller.stream,
        now: now,
        actionLabel: 'Presensi Masuk',
        onAction: () {},
      ),
    ),
  );
  await tester.pump();
  return () => tester.widget<PillButton>(find.byType(PillButton));
}

DeviceFix _fixAt(LatLng point, DateTime at, {double accuracy = 5}) => DeviceFix(
  latitude: point.latitude,
  longitude: point.longitude,
  accuracy: accuracy,
  isMocked: false,
  capturedAt: at,
);

/// Peristiwa stream tiba lewat microtask setelah frame; frame kedua
/// menggambar hasilnya.
Future<void> _deliver(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

void reviewTests() {
  test('office tanpa batas akurasi dianggap belum disiapkan', () {
    expect(
      OfficeArea.fromJson({
        'latitude': _lat,
        'longitude': _lng,
        'radiusMeters': 2,
      }),
      isNull,
    );
  });

  test('bacaan lebih tua dari 60 detik dinilai usang', () {
    final now = DateTime(2026, 12, 4, 8);
    final old = _fixAt(_north(1), now.subtract(const Duration(seconds: 61)));
    expect(evaluateGeofence(_area, old, now: now).state, GeofenceState.stale);
    final fresh = _fixAt(_north(1), now.subtract(const Duration(seconds: 59)));
    expect(
      evaluateGeofence(_area, fresh, now: now).state,
      GeofenceState.inside,
    );
    expect(() => requireInsideArea(_area, old), throwsA(isA<ServiceFailure>()));
  });

  testWidgets('Tombol nonaktif saat bacaan terakhir menjadi usang', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 4, 8);
    final controller = StreamController<DeviceFix>();
    addTearDown(controller.close);
    final button = await _openLocation(tester, controller, now: () => now);
    controller.add(_fixAt(_north(1), now));
    await _deliver(tester);
    expect(button().onPressed, isNotNull);

    now = now.add(const Duration(seconds: 61));
    await tester.pump(const Duration(seconds: 2));
    expect(button().onPressed, isNull);
    expect(find.text('Lokasi sudah usang'), findsOneWidget);
  });

  testWidgets('Tombol nonaktif saat izin dicabut atau stream berhenti', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 4, 8);
    final controller = StreamController<DeviceFix>();
    final button = await _openLocation(tester, controller, now: () => now);
    controller.add(_fixAt(_north(1), now));
    await _deliver(tester);
    expect(button().onPressed, isNotNull);

    controller.addError(
      const ServiceFailure('Izinkan akses lokasi melalui pengaturan aplikasi.'),
    );
    await _deliver(tester);
    expect(button().onPressed, isNull);
    expect(
      find.text('Izinkan akses lokasi melalui pengaturan aplikasi.'),
      findsOneWidget,
    );

    controller.add(_fixAt(_north(1), now));
    await _deliver(tester);
    expect(button().onPressed, isNotNull);
    await controller.close();
    await _deliver(tester);
    expect(button().onPressed, isNull);
  });

  testWidgets('Stream dihentikan saat app di background dan saat ditutup', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 4, 8);
    final controller = StreamController<DeviceFix>.broadcast();
    addTearDown(controller.close);
    final button = await _openLocation(tester, controller, now: () => now);
    expect(controller.hasListener, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await _deliver(tester);
    expect(controller.hasListener, isFalse);
    expect(button().onPressed, isNull);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _deliver(tester);
    expect(controller.hasListener, isTrue);

    await tester.pumpWidget(const SizedBox());
    expect(controller.hasListener, isFalse);
  });
}
