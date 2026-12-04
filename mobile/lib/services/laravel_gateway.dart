import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../models/admin_attendance.dart';

class AttendanceConfig {
  static const apiUrl = String.fromEnvironment('ATTENDANCE_API_URL');
  static const googleClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static Uri? get endpoint => parseEndpoint(apiUrl, allowLocal: kDebugMode);

  static Uri? parseEndpoint(String url, {required bool allowLocal}) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      return null;
    }
    if (uri.scheme == 'https') return uri;
    const localHosts = {'localhost', '127.0.0.1', '10.0.2.2', '::1'};
    return allowLocal && uri.scheme == 'http' && localHosts.contains(uri.host)
        ? uri
        : null;
  }
}

class ServiceFailure implements Exception {
  const ServiceFailure(this.message, {this.sessionEnded = false});

  final String message;
  final bool sessionEnded;

  @override
  String toString() => message;
}

class LaravelGateway implements AdminDataSource {
  LaravelGateway({http.Client? client, Uri? endpoint, this.googleLogin})
    : _client = client ?? http.Client(),
      _endpoint = endpoint ?? AttendanceConfig.endpoint;

  final http.Client _client;
  final Uri? _endpoint;
  final Future<String> Function()? googleLogin;
  Future<void>? _googleReady;
  String? _sessionToken;

  Future<Map<String, dynamic>> signIn() async {
    try {
      final googleToken = await (googleLogin ?? _getGoogleIdToken)();
      final result = await _request(
        'POST',
        '/login/google',
        data: {'idToken': googleToken},
        public: true,
      );
      return _acceptLogin(result);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const ServiceFailure('Masuk dengan Google dibatalkan.');
      }
      throw const ServiceFailure(
        'Login Google belum berhasil. Periksa akun dan konfigurasi aplikasi.',
      );
    }
  }

  /// Masuk PJ/admin dengan email dan kata sandi. Kata sandi hanya dikirim
  /// ke server dan tidak disimpan di aplikasi.
  Future<Map<String, dynamic>> loginWithPassword(
    String email,
    String password,
  ) async {
    final result = await _request(
      'POST',
      '/login/admin',
      data: {
        'email': email,
        'password': password,
        'device_name': 'SI-MELAYUR Android',
      },
      public: true,
      statusMessages: const {
        401: 'Email atau kata sandi salah.',
        422: 'Email atau kata sandi salah.',
        429: 'Terlalu banyak percobaan, coba lagi nanti.',
      },
    );
    return _acceptLogin(result);
  }

  Map<String, dynamic> _acceptLogin(Map<String, dynamic> result) {
    final token = result['token'];
    final access = result['access'];
    if (token is! String ||
        token.isEmpty ||
        access is! Map<String, dynamic> ||
        !{'participant', 'admin'}.contains(access['role'])) {
      throw const ServiceFailure('Respons login dari server tidak valid.');
    }
    _sessionToken = token;
    return access;
  }

  Future<String> _getGoogleIdToken() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw const ServiceFailure(
        'Login presensi tersedia di aplikasi Android.',
      );
    }
    _googleReady ??= GoogleSignIn.instance.initialize(
      serverClientId: AttendanceConfig.googleClientId,
    );
    try {
      await _googleReady;
    } catch (_) {
      _googleReady = null;
      rethrow;
    }
    final account = await GoogleSignIn.instance.authenticate();
    final token = account.authentication.idToken;
    if (token == null || token.isEmpty) {
      throw const ServiceFailure('Google belum memberikan bukti login.');
    }
    return token;
  }

  Future<Map<String, dynamic>> loadAttendance() =>
      _request('GET', '/attendance');

  Future<Map<String, dynamic>> recordAttendance(Map<String, dynamic> data) =>
      _request('POST', '/attendance', data: data);

  @override
  Future<AdminRoster> adminRoster(DateTime? date) async => AdminRoster.fromJson(
    await _request(
      'GET',
      '/admin/attendance',
      query: date == null ? null : {'date': apiDate(date)},
    ),
  );

  @override
  Future<AdminParticipantDetail> adminDetail(String id, DateTime date) async {
    if (!RegExp(r'^\d+$').hasMatch(id)) {
      throw const ServiceFailure('Peserta tidak ditemukan.');
    }
    return AdminParticipantDetail.fromJson(
      await _request(
        'GET',
        '/admin/attendance/$id',
        query: {'date': apiDate(date)},
      ),
    );
  }

  /// Tautan CSV bertanda tangan dari server (berlaku singkat), dibuka di peramban.
  @override
  Future<Uri> adminExportLink(DateTime date) async {
    final result = await _request(
      'POST',
      '/admin/attendance/export',
      query: {'date': apiDate(date)},
    );
    final url = result['url'];
    final uri = url is String ? Uri.tryParse(url) : null;
    final endpoint = _endpoint;
    if (uri == null ||
        endpoint == null ||
        uri.scheme != endpoint.scheme ||
        uri.host != endpoint.host) {
      throw const ServiceFailure('Tautan unduhan dari server tidak valid.');
    }
    return uri;
  }

  /// Ada token sesi Laravel di memori.
  bool get hasSession => _sessionToken != null;

  Future<void> signOut() async {
    try {
      if (_sessionToken != null) await _request('POST', '/logout');
    } finally {
      _sessionToken = null;
      if (_googleReady != null) await GoogleSignIn.instance.signOut();
    }
  }

  void close() => _client.close();

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? query,
    bool public = false,
    Map<int, String> statusMessages = const {},
  }) async {
    final endpoint = _endpoint;
    if (endpoint == null) {
      throw const ServiceFailure('Alamat API SI-MELAYUR belum dikonfigurasi.');
    }
    final token = _sessionToken;
    if (!public && token == null) {
      throw const ServiceFailure('Silakan masuk kembali.', sessionEnded: true);
    }

    final basePath = endpoint.path.replaceFirst(RegExp(r'/+$'), '');
    final request =
        http.Request(
            method,
            endpoint.replace(path: '$basePath$path', queryParameters: query),
          )
          ..followRedirects = false
          ..headers['Accept'] = 'application/json';
    if (!public) request.headers['Authorization'] = 'Bearer $token';
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }

    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 30));
      final raw = response.body;
      final dynamic decoded =
          response.headers['content-type']?.contains('application/json') == true
          ? jsonDecode(raw)
          : null;
      if (response.statusCode != 200) {
        final sessionEnded =
            !public &&
            (response.statusCode == 401 ||
                (decoded is Map && decoded['code'] == 'ACCESS_ENDED'));
        if (sessionEnded) _sessionToken = null;
        final known = statusMessages[response.statusCode];
        if (known != null) {
          throw ServiceFailure(known, sessionEnded: sessionEnded);
        }
        final message = decoded is Map ? decoded['message'] : null;
        throw ServiceFailure(
          response.statusCode >= 500 || message is! String
              ? 'Layanan SI-MELAYUR belum tersedia. Coba kembali.'
              : message,
          sessionEnded: sessionEnded,
        );
      }
      if (decoded is! Map<String, dynamic>) {
        throw const ServiceFailure('Respons server tidak valid. Coba kembali.');
      }
      return decoded;
    } on TimeoutException {
      throw const ServiceFailure(
        'Server belum merespons. Muat ulang riwayat sebelum mencoba kembali.',
      );
    } on http.ClientException {
      throw const ServiceFailure(
        'Server belum dapat dihubungi. Periksa koneksi dan coba kembali.',
      );
    } on FormatException {
      throw const ServiceFailure('Respons server tidak valid. Coba kembali.');
    }
  }
}
