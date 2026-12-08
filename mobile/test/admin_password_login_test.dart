import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:si_melayur/screens/admin/admin_login_screen.dart';
import 'package:si_melayur/screens/admin/admin_shell.dart';
import 'package:si_melayur/screens/common/connected_home.dart';
import 'package:si_melayur/screens/participant/connected_dashboard.dart';
import 'package:si_melayur/services/laravel_gateway.dart';
import 'package:si_melayur/theme/app_theme.dart';

// Data palsu khusus tes; bukan akun sungguhan.
const _email = 'pj.uji@example.test';
const _password = 'contoh-sandi-uji';

http.Response _json(Map<String, dynamic> data, [int status = 200]) =>
    http.Response(
      jsonEncode(data),
      status,
      headers: {'content-type': 'application/json'},
    );

class _Backend {
  _Backend(this.login);

  final http.Response Function() login;
  final requests = <String>[];
  Map<String, dynamic>? loginBody;

  LaravelGateway gateway() => LaravelGateway(
    endpoint: Uri.parse('https://office.test/api/mobile'),
    client: MockClient((request) async {
      final path = request.url.path.replaceFirst('/api/mobile', '');
      requests.add('${request.method} $path');
      if (path == '/login/admin') {
        loginBody = jsonDecode(request.body) as Map<String, dynamic>;
        return login();
      }
      if (path == '/logout') return _json({'loggedOut': true});
      if (path == '/admin/attendance') {
        return _json({
          'date': '2026-12-03',
          'summary': {'total': 0},
          'participants': <Object>[],
          'permissionsTracked': true,
        });
      }
      if (path == '/admin/leave') {
        return _json({'date': '2026-12-03', 'requests': <Object>[]});
      }
      return _json({'records': []});
    }),
  );
}

Future<LaravelGateway> _openAdminForm(
  WidgetTester tester,
  _Backend backend,
) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final gateway = backend.gateway();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: ConnectedHome(gateway: gateway),
    ),
  );
  final link = find.text('Akses Administrator');
  await tester.ensureVisible(link);
  await tester.tap(link);
  await tester.pumpAndSettle();
  expect(find.byType(AdminLoginScreen), findsOneWidget);
  return gateway;
}

Future<void> _submit(WidgetTester tester) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Email'), _email);
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Kata sandi'),
    _password,
  );
  final button = find.widgetWithText(FilledButton, 'Masuk');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

String _passwordField(WidgetTester tester) => tester
    .widget<TextFormField>(find.widgetWithText(TextFormField, 'Kata sandi'))
    .controller!
    .text;

void main() {
  testWidgets('Empty or malformed input is caught before any request', (
    tester,
  ) async {
    final backend = _Backend(() => _json({}));
    await _openAdminForm(tester, backend);
    final button = find.widgetWithText(FilledButton, 'Masuk');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'bukan-email',
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Format email belum benar.'), findsOneWidget);
    expect(backend.requests, isEmpty);
  });

  testWidgets('Admin password login opens the admin panel', (tester) async {
    final backend = _Backend(
      () => _json({
        'token': 'sesi-uji',
        'access': {'name': 'PJ Uji', 'role': 'admin', 'email': _email},
      }),
    );
    final gateway = await _openAdminForm(tester, backend);
    await _submit(tester);
    expect(backend.loginBody, {
      'email': _email,
      'password': _password,
      'device_name': 'SI-MELAYUR Android',
    });
    expect(find.byType(AdminShell), findsOneWidget);
    // Daftar izin/sakit ikut dimuat sekali setelah tanggal roster diketahui;
    // area presensi dimuat untuk baris Pengaturan Area Presensi di Profil.
    expect(backend.requests, [
      'POST /login/admin',
      'GET /admin/attendance',
      'GET /admin/office',
      'GET /admin/leave',
    ]);
    expect(find.text('Belum ada peserta aktif'), findsOneWidget);
    expect(gateway.hasSession, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Completing login after leaving the form is safe', (
    tester,
  ) async {
    final login = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: AdminLoginScreen(onPasswordSignIn: (_, _) => login.future),
      ),
    );
    await _submit(tester);
    await tester.pumpWidget(const SizedBox.shrink());
    login.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('A participant role through the admin form is dropped', (
    tester,
  ) async {
    final backend = _Backend(
      () => _json({
        'token': 'sesi-uji',
        'access': {'name': 'Peserta', 'role': 'participant'},
      }),
    );
    final gateway = await _openAdminForm(tester, backend);
    await _submit(tester);
    expect(
      find.text('Akun ini tidak terdaftar sebagai PJ/admin.'),
      findsOneWidget,
    );
    expect(backend.requests, ['POST /login/admin', 'POST /logout']);
    expect(gateway.hasSession, isFalse);
    expect(find.byType(ConnectedDashboard), findsNothing);
    expect(_passwordField(tester), isEmpty);
  });

  testWidgets('Wrong credentials (401) show a clear message', (tester) async {
    final backend = _Backend(() => _json({'message': 'Unauthenticated.'}, 401));
    final gateway = await _openAdminForm(tester, backend);
    await _submit(tester);
    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
    expect(gateway.hasSession, isFalse);
    expect(find.byType(AdminLoginScreen), findsOneWidget);
    expect(_passwordField(tester), isEmpty);
  });

  testWidgets('Rate limiting (429) asks to try again later', (tester) async {
    final backend = _Backend(
      () => _json({'message': 'Too Many Attempts.'}, 429),
    );
    await _openAdminForm(tester, backend);
    await _submit(tester);
    expect(
      find.text('Terlalu banyak percobaan, coba lagi nanti.'),
      findsOneWidget,
    );
    expect(_passwordField(tester), isEmpty);
  });
}
