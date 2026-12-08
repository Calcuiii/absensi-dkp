import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/daily_tasks.dart';
import 'package:si_melayur/theme/app_theme.dart';
import 'package:si_melayur/widgets/today_tasks_ring.dart';

void main() {
  group('DailyTaskList', () {
    test('add, complete, undo and save per account per date', () async {
      final store = MemoryTaskStore();
      final today = DailyTaskList(
        store,
        account: 'Uji@Example.test',
        day: '2026-12-05',
      );
      await today.load();
      final meeting = await today.add('  Rapat tim ', time: '13.00');
      await today.add('Isi logbook', time: '09.00');
      expect(await today.add('   '), isNull);
      expect(meeting!.title, 'Rapat tim');
      expect(today.open.map((t) => t.title), ['Isi logbook', 'Rapat tim']);

      await today.setDone(meeting.id, true);
      expect(today.done.single.title, 'Rapat tim');
      await today.setDone(meeting.id, false);
      expect(today.done, isEmpty);

      final removed = await today.remove(meeting.id);
      expect(today.tasks.map((t) => t.title), ['Isi logbook']);
      await today.restore(removed!.$1, removed.$2);
      expect(today.tasks.map((t) => t.title), ['Rapat tim', 'Isi logbook']);

      final again = DailyTaskList(
        store,
        account: 'uji@example.test',
        day: '2026-12-05',
      );
      await again.load();
      expect(again.tasks.map((t) => t.title), ['Rapat tim', 'Isi logbook']);
      expect(again.tasks.first.time, '13.00');

      final tomorrow = DailyTaskList(
        store,
        account: 'uji@example.test',
        day: '2026-12-06',
      );
      await tomorrow.load();
      expect(tomorrow.tasks, isEmpty);

      final other = DailyTaskList(
        store,
        account: 'lain@example.test',
        day: '2026-12-05',
      );
      await other.load();
      expect(other.tasks, isEmpty);
    });

    test('ignores broken saved data and invalid times', () async {
      final store = MemoryTaskStore()
        ..values[taskKey('uji@example.test', '2026-12-05')] = 'bukan json';
      final list = DailyTaskList(
        store,
        account: 'uji@example.test',
        day: '2026-12-05',
      );
      await list.load();
      expect(list.tasks, isEmpty);
      final task = await list.add('Tugas', time: '25.00');
      expect(task!.time, isNull);
    });
  });

  test('late check-in follows the server rule', () {
    expect(isLateCheckIn('07.30', '07:30'), isFalse);
    expect(isLateCheckIn('07.31', '07:30'), isTrue);
    expect(isLateCheckIn('07.48', '07.30'), isTrue);
    expect(isLateCheckIn(null, '07:30'), isFalse);
    expect(isLateCheckIn('08.05', '08:15'), isFalse);
  });

  Future<MemoryTaskStore> show(
    WidgetTester tester, {
    List<Map<String, dynamic>> records = const [],
    Map<String, dynamic> office = const {
      'latitude': -7.328587,
      'longitude': 112.72936,
      'radiusMeters': 75,
      'maxAccuracyMeters': 20,
    },
    MemoryTaskStore? store,
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tasks = store ?? MemoryTaskStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ConnectedDashboard(
          access: const {
            'name': 'Peserta Uji',
            'email': 'uji@example.test',
            'role': 'participant',
          },
          office: office,
          records: records,
          historyLoaded: true,
          busy: false,
          // 10.24 WIB, 5 Desember 2026.
          now: DateTime.utc(2026, 12, 5, 3, 24),
          taskStore: tasks,
          onRefresh: () {},
          onCheckIn: () {},
          onCheckOut: () {},
          onLogout: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tasks;
  }

  Map<String, dynamic> checkedInAt(String utc) => {
    'date': '2026-12-05',
    'checkIn': {'at': utc},
  };

  testWidgets('late check-in shows a small Terlambat chip without minutes', (
    tester,
  ) async {
    await show(tester, records: [checkedInAt('2026-12-05T00:48:00Z')]);
    expect(find.text('07.48'), findsOneWidget);
    expect(find.text('Terlambat'), findsOneWidget);
    expect(find.textContaining('menit'), findsNothing);
    expect(find.text('Progres presensi hari ini'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on-time check-in has no Terlambat chip', (tester) async {
    await show(tester, records: [checkedInAt('2026-12-05T00:28:00Z')]);
    expect(find.text('07.28'), findsOneWidget);
    expect(find.text('Terlambat'), findsNothing);
  });

  testWidgets('server deadline is used when the API sends one', (tester) async {
    await show(
      tester,
      records: [checkedInAt('2026-12-05T00:48:00Z')],
      office: const {
        'latitude': -7.328587,
        'longitude': 112.72936,
        'radiusMeters': 75,
        'maxAccuracyMeters': 20,
        'checkInDeadline': '08:00',
      },
    );
    expect(find.text('Terlambat'), findsNothing);
  });

  testWidgets('v3: add inline, tick done, undo, saved', (tester) async {
    final store = await show(tester);
    final input = find.byType(TextField);
    await tester.scrollUntilVisible(
      input,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('0/2'), findsOneWidget);
    expect(find.text('OTOMATIS'), findsNWidgets(2));
    await tester.enterText(input, 'Rapat tim');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Rapat tim'), findsOneWidget);
    expect(find.text('PRIBADI'), findsOneWidget);
    expect(find.text('0/3'), findsOneWidget);
    expect(
      store.values[taskKey('uji@example.test', '2026-12-05')],
      contains('Rapat tim'),
    );

    final row = find
        .ancestor(of: find.text('Rapat tim'), matching: find.byType(Row))
        .last;
    await tester.tap(
      find.descendant(of: row, matching: find.byType(InkWell)).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('1/3'), findsOneWidget);
    expect(find.text('Sudah selesai · 1'), findsOneWidget);
    expect(find.text('"Rapat tim" selesai'), findsOneWidget);

    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    expect(find.text('0/3'), findsOneWidget);
    expect(find.textContaining('Sudah selesai'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('v3: TalkBack can tick a task and delete it', (tester) async {
    final handle = tester.ensureSemantics();
    final store = MemoryTaskStore();
    final list = DailyTaskList(
      store,
      account: 'uji@example.test',
      day: '2026-12-05',
    );
    await list.add('Kirim laporan harian ke PJ', time: '15.00');
    await list.add('Isi logbook');
    await show(tester, store: store);

    final row = find.bySemanticsLabel(
      RegExp('^Kirim laporan harian ke PJ, 15.00'),
    );
    await tester.ensureVisible(row);
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      tester.getSemantics(row).id,
      SemanticsAction.tap,
    );
    await tester.pumpAndSettle();
    expect(find.text('Sudah selesai · 1'), findsOneWidget);

    final node = tester.getSemantics(
      find.bySemanticsLabel(RegExp('^Isi logbook, Hari ini')),
    );
    final action = node
        .getSemanticsData()
        .customSemanticsActionIds!
        .map(CustomSemanticsAction.getAction)
        .firstWhere((a) => a!.label == 'Hapus tugas')!;
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.customAction,
      CustomSemanticsAction.getIdentifier(action),
    );
    await tester.pumpAndSettle();
    expect(find.text('Isi logbook'), findsNothing);
    handle.dispose();
  });

  testWidgets('v3: done ring turns with arrows and reopens a task', (
    tester,
  ) async {
    final store = MemoryTaskStore();
    final list = DailyTaskList(
      store,
      account: 'uji@example.test',
      day: '2026-12-05',
    );
    final a = await list.add('Isi logbook');
    await list.setDone(a!.id, true);
    await show(
      tester,
      store: store,
      records: [checkedInAt('2026-12-05T00:48:00Z')],
    );
    final next = find.byTooltip('Tugas selesai berikutnya');
    await tester.scrollUntilVisible(
      next,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Sudah selesai · 2'), findsOneWidget);
    expect(find.text('Jam 07.48 · Terlambat'), findsOneWidget);

    await tester.tap(next);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Isi logbook'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Sudah selesai · 1'), findsOneWidget);
    expect(find.text('PRIBADI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [360.0, 412.0]) {
    testWidgets('v3: done ring stays inside the box at ${width.toInt()} dp', (
      tester,
    ) async {
      final store = MemoryTaskStore();
      final list = DailyTaskList(
        store,
        account: 'uji@example.test',
        day: '2026-12-05',
      );
      for (final title in ['Laporan magang', 'Laporan mingguan', 'Logbook']) {
        final t = await list.add(title);
        await list.setDone(t!.id, true);
      }
      await show(tester, store: store, width: width);
      final clip = find.byKey(const ValueKey('done-ring-clip'));
      await tester.scrollUntilVisible(
        clip,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final box = tester.getRect(find.byType(TodayTasksRing));
      expect(box.left, greaterThanOrEqualTo(0));
      expect(box.right, lessThanOrEqualTo(width));
      Rect clipRect() => tester.getRect(clip);
      void inside() {
        final r = clipRect();
        expect(r.left, greaterThanOrEqualTo(box.left + 8));
        expect(r.right, lessThanOrEqualTo(box.right - 8));
        expect(
          tester.renderObject<RenderClipRect>(clip).clipBehavior,
          Clip.hardEdge,
        );
      }

      inside();
      // Saat digeser (belum dilepas) pun tetap dipotong di dalam kotak.
      final gesture = await tester.startGesture(clipRect().center);
      for (var i = 0; i < 5; i++) {
        await gesture.moveBy(const Offset(-30, 0));
        await tester.pump(const Duration(milliseconds: 16));
        inside();
      }
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 120));
      inside();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
