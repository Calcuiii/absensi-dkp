import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/models/leave.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/attendance_reminders.dart';
import 'package:si_melayur/services/attendance_schedule.dart';
import 'package:si_melayur/services/daily_tasks.dart';
import 'package:si_melayur/services/reminder_notifications.dart';
import 'package:si_melayur/theme/app_theme.dart';

/// Waktu WIB sebagai instan UTC.
DateTime wib(int day, int hour, [int minute = 0, int second = 0]) =>
    DateTime.utc(
      2026,
      12,
      day,
      hour,
      minute,
      second,
    ).subtract(const Duration(hours: 7));

Map<String, dynamic> record(int day, {String? checkIn, String? checkOut}) {
  Map<String, dynamic>? sample(String? hhmm) {
    if (hhmm == null) return null;
    final p = hhmm.split('.');
    return {'at': wib(day, int.parse(p[0]), int.parse(p[1])).toIso8601String()};
  }

  return {
    'date': '2026-12-${day.toString().padLeft(2, '0')}',
    'checkIn': sample(checkIn),
    'checkOut': sample(checkOut),
  };
}

List<String> labels(List<AttendanceReminder> items) =>
    items.map((r) => '${r.day.substring(8)} ${r.time} ${r.kind.name}').toList();

class FakeScheduler implements ReminderScheduler {
  FakeScheduler({this.granted = false, this.grantOnRequest = true});

  bool granted;
  final bool grantOnRequest;
  int requests = 0;
  List<AttendanceReminder> scheduled = const [];
  VoidCallback? onOpen;

  @override
  bool get available => true;

  @override
  Future<void> init(VoidCallback onOpen) async => this.onOpen = onOpen;

  @override
  Future<bool> permitted() async => granted;

  @override
  Future<bool> requestPermission() async {
    requests++;
    granted = grantOnRequest;
    return granted;
  }

  @override
  Future<void> replaceAll(List<AttendanceReminder> reminders) async =>
      scheduled = List.of(reminders);
}

void main() {
  // 14 Desember 2026 hari Senin.
  group('planReminders', () {
    test('hari kerja saja: masuk 07.15 dan belum masuk 07.31', () {
      final plan = planReminders(
        now: wib(14, 6),
        settings: const ReminderSettings(),
        context: const ReminderContext(),
      );
      expect(labels(plan), [
        for (final d in ['14', '15', '16', '17', '18']) ...[
          '$d 07.15 checkIn',
          '$d 07.31 missed',
        ],
      ]);
      expect(plan.first.title, 'Jangan lupa presensi masuk');
      expect(
        plan.first.body,
        'Batas masuk 07.30, tinggal 15 menit lagi. '
        'Pastikan sudah di area kantor.',
      );
      expect(plan[1].title, 'Kamu belum presensi masuk');
    });

    test('sudah masuk: hari ini hanya pengingat pulang 15.30', () {
      final plan = planReminders(
        now: wib(14, 7, 12),
        settings: const ReminderSettings(),
        context: ReminderContext(records: [record(14, checkIn: '07.10')]),
        days: 2,
      );
      expect(labels(plan), [
        '14 15.30 checkOut',
        '15 07.15 checkIn',
        '15 07.31 missed',
      ]);
      expect(plan.first.title, 'Waktunya presensi pulang');
    });

    test('sudah pulang atau belum masuk: tanpa pengingat pulang', () {
      final done = planReminders(
        now: wib(14, 15),
        settings: const ReminderSettings(),
        context: ReminderContext(
          records: [record(14, checkIn: '07.10', checkOut: '14.55')],
        ),
        days: 1,
      );
      expect(done, isEmpty);
      final absent = planReminders(
        now: wib(14, 9),
        settings: const ReminderSettings(),
        context: const ReminderContext(),
        days: 1,
      );
      expect(absent, isEmpty);
    });

    test('jam yang sudah lewat tidak dijadwalkan', () {
      final plan = planReminders(
        now: wib(14, 7, 20),
        settings: const ReminderSettings(),
        context: const ReminderContext(),
        days: 1,
      );
      expect(labels(plan), ['14 07.31 missed']);
    });

    test('mengikuti pilihan menit, sakelar, dan batas dari server', () {
      final plan = planReminders(
        now: wib(14, 5),
        settings: const ReminderSettings(leadMinutes: 30, missed: false),
        context: ReminderContext.from(
          access: const {},
          schedule: AttendanceSchedule.fromResponse(const {
            'office': {'checkInDeadline': '08:00'},
          }),
        ),
        days: 1,
      );
      expect(labels(plan), ['14 07.30 checkIn']);
      expect(plan.single.body, startsWith('Batas masuk 08.00, tinggal 30'));
    });

    test('jam pulang mengikuti jadwal baru, status masuk tetap sama', () {
      final context = ReminderContext.from(
        access: const {},
        schedule: AttendanceSchedule.fromResponse(const {
          'schedule': {'checkInDeadline': '08:00', 'checkOutOpens': '16:15'},
        }),
        records: [
          {...record(14, checkIn: '07.48'), 'checkInDeadline': '07:30'},
        ],
      );
      final plan = planReminders(
        now: wib(14, 10),
        settings: const ReminderSettings(),
        context: context,
        days: 2,
      );
      expect(labels(plan), [
        '14 16.15 checkOut',
        '15 07.45 checkIn',
        '15 08.01 missed',
      ]);
      final recorded = inboxItems(
        now: wib(14, 10),
        settings: const ReminderSettings(),
        context: context,
      ).singleWhere((item) => item.kind == ReminderKind.recordedIn);
      expect(recorded.body, 'Masuk 07.48, lewat dari batas 07.30.');
      expect(recorded.late, isTrue);
    });

    test('lewati di luar periode magang dan hari izin/sakit', () {
      final plan = planReminders(
        now: wib(14, 5),
        settings: const ReminderSettings(missed: false),
        context: ReminderContext.from(
          access: const {'startDate': '2026-12-15', 'endDate': '2026-12-17'},
          leaves: [
            LeaveRequest(
              id: 'L1',
              type: LeaveType.sick,
              startDate: DateTime(2026, 12, 16),
              endDate: DateTime(2026, 12, 16),
            ),
          ],
        ),
      );
      expect(labels(plan), ['15 07.15 checkIn', '17 07.15 checkIn']);
    });

    test('waktu dan id notifikasi', () {
      const r = AttendanceReminder(
        kind: ReminderKind.missed,
        day: '2026-12-14',
        time: '07.31',
        title: '',
        body: '',
      );
      expect(r.at, DateTime.utc(2026, 12, 14, 0, 31));
      expect(r.id, 2612141);
    });
  });

  group('inboxItems', () {
    test('hari ini dan kemarin, terbaru lebih dulu', () {
      final items = inboxItems(
        now: wib(15, 16, 30),
        settings: const ReminderSettings(),
        context: ReminderContext(
          records: [
            record(14, checkIn: '07.48'),
            record(15, checkIn: '07.05', checkOut: '16.10'),
          ],
        ),
      );
      expect(labels(items), [
        '15 16.10 recordedOut',
        '15 15.30 checkOut',
        '15 07.05 recordedIn',
        '14 15.30 checkOut',
        '14 07.48 recordedIn',
        '14 07.31 missed',
        '14 07.15 checkIn',
      ]);
      final late = items[4];
      expect(late.late, isTrue);
      expect(late.body, 'Masuk 07.48, lewat dari batas 07.30.');
    });

    test('belum jatuh tempo dan pengingat mati tidak muncul', () {
      final items = inboxItems(
        now: wib(15, 7, 20),
        settings: const ReminderSettings(checkIn: false),
        context: const ReminderContext(),
      );
      // Kemarin (Senin) hanya "belum masuk"; hari ini 07.31 belum tiba.
      expect(labels(items), ['14 07.31 missed']);
    });
  });

  test('pengaturan tersimpan dan nilai rusak kembali ke bawaan', () {
    const s = ReminderSettings(leadMinutes: 5, checkOut: false, asked: true);
    final back = ReminderSettings.decode(s.encode());
    expect(back.leadMinutes, 5);
    expect(back.checkOut, isFalse);
    expect(back.asked, isTrue);
    expect(ReminderSettings.decode('{"leadMinutes": 12}').leadMinutes, 15);
    expect(ReminderSettings.decode('bukan json').checkIn, isTrue);
  });

  group('ReminderController', () {
    test(
      'sinkronisasi mengganti alarm pulang dan menutup kartu jadwal lama',
      () async {
        final scheduler = FakeScheduler(granted: true);
        final controller = ReminderController(
          scheduler: scheduler,
          store: MemoryTaskStore(),
          clock: () => wib(14, 12),
        );
        addTearDown(controller.dispose);
        final records = [record(14, checkIn: '07.10')];
        await controller.sync(ReminderContext(records: records));
        expect(scheduler.scheduled.first.time, '15.30');
        controller.banner.value = scheduler.scheduled.first;
        await controller.sync(
          ReminderContext(
            records: records,
            schedule: const AttendanceSchedule(checkOutOpens: '16.00'),
          ),
        );
        expect(controller.banner.value, isNull);
        expect(scheduler.scheduled.first.time, '16.00');
        expect(
          scheduler.scheduled.where((item) => item.time == '15.30'),
          isEmpty,
        );
      },
    );

    test(
      'tanpa izin HP tidak ada jadwal; setelah diizinkan dijadwalkan',
      () async {
        final scheduler = FakeScheduler();
        final c = ReminderController(
          scheduler: scheduler,
          store: MemoryTaskStore(),
          clock: () => wib(14, 6),
        );
        await c.sync(const ReminderContext());
        expect(scheduler.scheduled, isEmpty);
        await c.answerInvite(enable: true);
        expect(scheduler.requests, 1);
        expect(c.settings.asked, isTrue);
        expect(scheduler.scheduled, hasLength(10));
        await c.update(c.settings.copyWith(checkIn: false, missed: false));
        expect(scheduler.scheduled, isEmpty);
        await c.clear();
        expect(scheduler.scheduled, isEmpty);
      },
    );

    test('"Nanti saja" tidak meminta izin', () async {
      final scheduler = FakeScheduler();
      final store = MemoryTaskStore();
      final c = ReminderController(scheduler: scheduler, store: store);
      await c.sync(const ReminderContext());
      await c.answerInvite(enable: false);
      expect(scheduler.requests, 0);
      expect(
        store.values[ReminderSettings.storageKey],
        contains('"asked":true'),
      );
    });
  });

  group('tampilan', () {
    Future<ReminderController> pumpDashboard(
      WidgetTester tester, {
      FakeScheduler? scheduler,
      MemoryTaskStore? store,
      List<Map<String, dynamic>> records = const [],
      DateTime? at,
    }) async {
      final time = at ?? wib(15, 16, 30);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = ReminderController(
        scheduler: scheduler ?? FakeScheduler(),
        store: store ?? MemoryTaskStore(),
        clock: () => time,
      );
      await c.sync(ReminderContext(records: records));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: ConnectedDashboard(
            access: const {
              'name': 'Peserta Uji',
              'email': 'peserta@example.test',
              'role': 'participant',
            },
            records: records,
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

    testWidgets('lembar ajakan sekali, Aktifkan meminta izin', (tester) async {
      final scheduler = FakeScheduler();
      final c = await pumpDashboard(
        tester,
        scheduler: scheduler,
        records: [record(15, checkIn: '07.05')],
      );
      expect(find.text('Aktifkan pengingat presensi?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('notif-invite-enable')));
      await tester.pumpAndSettle();
      expect(find.text('Aktifkan pengingat presensi?'), findsNothing);
      expect(scheduler.requests, 1);
      expect(c.settings.asked, isTrue);
      // 16.30: pulang hari ini sudah lewat; mulai besok pagi.
      expect(labels(scheduler.scheduled).first, '16 07.15 checkIn');
    });

    testWidgets('lembar ajakan tidak muncul lagi setelah dijawab', (
      tester,
    ) async {
      final store = MemoryTaskStore()
        ..values[ReminderSettings.storageKey] = const ReminderSettings(
          asked: true,
        ).encode();
      await pumpDashboard(tester, store: store);
      expect(find.text('Aktifkan pengingat presensi?'), findsNothing);
    });

    testWidgets('lonceng membuka daftar notifikasi', (tester) async {
      final store = MemoryTaskStore()
        ..values[ReminderSettings.storageKey] = const ReminderSettings(
          asked: true,
        ).encode();
      final c = await pumpDashboard(
        tester,
        scheduler: FakeScheduler(granted: true),
        store: store,
        records: [record(15, checkIn: '07.48')],
      );
      expect(c.unread, isTrue);
      await tester.tap(find.byKey(const ValueKey('notif-bell')));
      await tester.pumpAndSettle();
      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('Hari ini'), findsOneWidget);
      expect(find.text('Waktunya presensi pulang'), findsOneWidget);
      expect(find.text('Presensi masuk tercatat'), findsOneWidget);
      expect(find.text('Terlambat'), findsWidgets);
      expect(find.text('Kemarin'), findsOneWidget);
      expect(c.unread, isFalse);
    });

    testWidgets('pengaturan: pilih 30 menit dan matikan pengingat pulang', (
      tester,
    ) async {
      final scheduler = FakeScheduler(granted: true);
      final store = MemoryTaskStore()
        ..values[ReminderSettings.storageKey] = const ReminderSettings(
          asked: true,
        ).encode();
      final c = await pumpDashboard(tester, scheduler: scheduler, store: store);
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      final open = find.byKey(const ValueKey('open-notification-settings'));
      await tester.ensureVisible(open);
      await tester.pumpAndSettle();
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.text('Pengaturan notifikasi'), findsOneWidget);
      expect(find.text('Sebelum batas 07.30'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('notif-lead-30')));
      await tester.pumpAndSettle();
      expect(c.settings.leadMinutes, 30);
      expect(labels(scheduler.scheduled).first, '16 07.00 checkIn');
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('notif-row-checkout')),
          matching: find.bySemanticsLabel('Pengingat pulang'),
        ),
      );
      await tester.pumpAndSettle();
      expect(c.settings.checkOut, isFalse);
      expect(
        ReminderSettings.decode(store.values[ReminderSettings.storageKey]),
        isA<ReminderSettings>()
            .having((s) => s.leadMinutes, 'lead', 30)
            .having((s) => s.checkOut, 'checkOut', false),
      );
    });

    testWidgets('kartu 07.31 tampil dan jadwal Android tetap aktif', (
      tester,
    ) async {
      final scheduler = FakeScheduler(granted: true);
      final store = MemoryTaskStore()
        ..values[ReminderSettings.storageKey] = const ReminderSettings(
          asked: true,
        ).encode();
      final c = await pumpDashboard(
        tester,
        scheduler: scheduler,
        store: store,
        at: wib(14, 7, 30, 30),
      );
      final androidSchedule = scheduler.scheduled;
      expect(labels(androidSchedule).first, '14 07.31 missed');
      expect(find.byKey(const ValueKey('reminder-banner')), findsNothing);
      await tester.pump(const Duration(seconds: 28));
      expect(scheduler.scheduled, same(androidSchedule));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(scheduler.scheduled, same(androidSchedule));
      expect(find.byKey(const ValueKey('reminder-banner')), findsOneWidget);
      expect(find.text('Kamu belum presensi masuk'), findsOneWidget);
      expect(find.text('SI-MELAYUR · Presensi'), findsOneWidget);
      expect(find.text('Terlambat'), findsOneWidget);
      expect(find.text('Presensi sekarang'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('banner-later')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reminder-banner')), findsNothing);
      expect(c.banner.value, isNull);
    });

    testWidgets('kartu: Presensi sekarang membuka Beranda', (tester) async {
      final store = MemoryTaskStore()
        ..values[ReminderSettings.storageKey] = const ReminderSettings(
          asked: true,
        ).encode();
      await pumpDashboard(
        tester,
        scheduler: FakeScheduler(granted: true),
        store: store,
        at: wib(14, 7, 14, 50),
      );
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('Jangan lupa presensi masuk'), findsOneWidget);
      expect(find.text('Terlambat'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('banner-action')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('reminder-banner')), findsNothing);
      expect(find.text('Halo, Peserta!\nSiap presensi?'), findsOneWidget);
    });

    for (final secondsBeforeReminder in [30, 2]) {
      testWidgets('jadwal 07.15 tetap aktif saat layar dikunci '
          '$secondsBeforeReminder detik sebelumnya', (tester) async {
        final scheduler = FakeScheduler(granted: true);
        final store = MemoryTaskStore()
          ..values[ReminderSettings.storageKey] = const ReminderSettings(
            asked: true,
          ).encode();
        await pumpDashboard(
          tester,
          scheduler: scheduler,
          store: store,
          at: wib(14, 7, 14, 30),
        );
        final androidSchedule = scheduler.scheduled;
        expect(labels(androidSchedule).first, '14 07.15 checkIn');
        await tester.pump(Duration(seconds: 30 - secondsBeforeReminder));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(Duration(seconds: secondsBeforeReminder + 1));
        expect(find.byKey(const ValueKey('reminder-banner')), findsNothing);
        expect(scheduler.scheduled, same(androidSchedule));
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(scheduler.scheduled, same(androidSchedule));
      });
    }

    testWidgets('notifikasi diketuk: kembali ke Beranda', (tester) async {
      final scheduler = FakeScheduler(granted: true);
      final store = MemoryTaskStore()
        ..values[ReminderSettings.storageKey] = const ReminderSettings(
          asked: true,
        ).encode();
      await pumpDashboard(tester, scheduler: scheduler, store: store);
      await tester.tap(find.byTooltip('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Halo, Peserta!\nSiap presensi?'), findsNothing);
      scheduler.onOpen!();
      await tester.pumpAndSettle();
      expect(find.text('Halo, Peserta!\nSiap presensi?'), findsOneWidget);
    });
  });
}
