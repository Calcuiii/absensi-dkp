import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_melayur/widgets/glass_widgets.dart';

Future<void> _show(
  WidgetTester tester, {
  VoidCallback? onPressed,
  String label = 'Presensi Masuk',
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 360,
          child: PillButton(
            label: label,
            icon: Icons.login_rounded,
            onPressed: onPressed,
          ),
        ),
      ),
    ),
  ),
);

/// Lebar lintasan bulatan: 360 - 14 (padding) - 52 (bulatan).
const _travel = 360 - 14 - 52.0;

void main() {
  testWidgets('ketukan hanya menggoyang bulatan, tidak presensi', (
    tester,
  ) async {
    var calls = 0;
    await _show(tester, onPressed: () => calls++);
    await tester.tap(find.byType(PillButton));
    await tester.pumpAndSettle();
    expect(calls, 0);
  });

  testWidgets('geser kurang dari 85% kembali ke kiri', (tester) async {
    var calls = 0;
    await _show(tester, onPressed: () => calls++);
    await tester.drag(find.byType(PillButton), const Offset(_travel * 0.8, 0));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.byIcon(Icons.login_rounded), findsOneWidget);
  });

  testWidgets('geser sampai ujung memicu presensi sekali', (tester) async {
    var calls = 0;
    await _show(tester, onPressed: () => calls++);
    await tester.drag(find.byType(PillButton), const Offset(_travel + 40, 0));
    await tester.pump();
    expect(calls, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Geseran kedua saat masih memproses tidak mengirim ulang.
    await tester.drag(find.byType(PillButton), const Offset(_travel + 40, 0));
    await tester.pump();
    expect(calls, 1);

    // Tanpa perubahan status, bulatan kembali sendiri.
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('kembali ke kiri setelah aksi selesai (sibuk lalu aktif)', (
    tester,
  ) async {
    var calls = 0;
    void action() => calls++;
    await _show(tester, onPressed: action);
    await tester.drag(find.byType(PillButton), const Offset(_travel + 40, 0));
    await tester.pump();
    await _show(tester); // sibuk: tombol nonaktif
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await _show(tester, onPressed: action); // selesai
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(calls, 1);
  });

  testWidgets('nonaktif tidak bisa digeser', (tester) async {
    await _show(tester);
    await tester.drag(find.byType(PillButton), const Offset(_travel + 40, 0));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('pembaca layar bisa mengaktifkan tanpa menggeser', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var calls = 0;
    await _show(tester, onPressed: () => calls++);
    expect(find.bySemanticsLabel('Geser untuk presensi masuk'), findsOneWidget);
    tester.semantics.tap(find.semantics.byLabel('Geser untuk presensi masuk'));
    await tester.pump();
    expect(calls, 1);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    semantics.dispose();
  });
}
