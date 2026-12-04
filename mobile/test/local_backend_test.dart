import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:si_melayur/services/laravel_gateway.dart';

http.Response jsonResponse(Map<String, dynamic> data, [int status = 200]) =>
    http.Response(
      jsonEncode(data),
      status,
      headers: {'content-type': 'application/json'},
    );

void main() {
  test('Android emulator may use local HTTP and release requires HTTPS', () {
    const local = 'http://10.0.2.2:8000/api/mobile';
    expect(AttendanceConfig.parseEndpoint(local, allowLocal: true), isNotNull);
    expect(AttendanceConfig.parseEndpoint(local, allowLocal: false), isNull);
    expect(
      AttendanceConfig.parseEndpoint('http://example.test', allowLocal: true),
      isNull,
    );
    expect(
      AttendanceConfig.parseEndpoint(
        'https://example.test/api/mobile',
        allowLocal: false,
      ),
      isNotNull,
    );
  });

  test(
    'Flutter passes the Google proof to Laravel and uses the returned session',
    () async {
      final requests = <String>[];
      final gateway = LaravelGateway(
        endpoint: Uri.parse('https://office.test/si-melayur/api/mobile/'),
        googleLogin: () async => 'example-google-proof',
        client: MockClient((request) async {
          expect(request.url.path, startsWith('/si-melayur/api/mobile/'));
          final authorization = request.headers.entries
              .where((entry) => entry.key.toLowerCase() == 'authorization')
              .map((entry) => entry.value)
              .firstOrNull;
          requests.add('${request.method} ${request.url.pathSegments.last}');
          if (request.url.path.endsWith('/login/google')) {
            expect(authorization, isNull);
            expect(jsonDecode(request.body), {
              'idToken': 'example-google-proof',
            });
            return jsonResponse({
              'token': 'example-laravel-session',
              'access': {'name': 'Peserta Uji', 'role': 'participant'},
            });
          }
          expect(authorization, 'Bearer example-laravel-session');
          if (request.method == 'GET') return jsonResponse({'records': []});
          return jsonResponse({'loggedOut': true});
        }),
      );
      addTearDown(gateway.close);

      expect((await gateway.signIn())['name'], 'Peserta Uji');
      expect(await gateway.loadAttendance(), {'records': []});
      await gateway.signOut();
      await expectLater(
        gateway.loadAttendance(),
        throwsA(
          isA<ServiceFailure>().having(
            (failure) => failure.sessionEnded,
            'session ended',
            true,
          ),
        ),
      );
      expect(requests, ['POST google', 'GET attendance', 'POST logout']);
    },
  );
}
