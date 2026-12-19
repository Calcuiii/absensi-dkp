import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../models/admin_attendance.dart';
import '../models/admin_office.dart';
import '../models/leave.dart';
import 'attendance_schedule.dart';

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

class LaravelGateway
    implements
        AdminDataSource,
        LeaveAdminSource,
        AdminOfficeSource,
        AdminScheduleSource {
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

  /// Tautan rekap Excel bertanda tangan untuk seluruh peserta pada tanggal pilihan.
  @override
  Future<Uri> adminExportLink(DateTime date) async {
    final result = await _request(
      'POST',
      '/admin/attendance/export',
      query: {'date': apiDate(date)},
    );
    return _sameHost(result['url']);
  }

  /// Area presensi yang sedang berlaku untuk peserta.
  @override
  Future<AdminOffice> adminOffice() async =>
      AdminOffice.fromJson(await _request('GET', '/admin/office'));

  @override
  Future<AttendanceSchedule> adminSchedule() => _scheduleRequest('GET');

  @override
  Future<AttendanceSchedule> saveSchedule(AttendanceSchedule hours) =>
      _scheduleRequest('PUT', hours.toJson());

  Future<AttendanceSchedule> _scheduleRequest(
    String method, [
    Map<String, dynamic>? data,
  ]) async {
    final response = await _request(
      method,
      '/admin/schedule',
      data: data,
      statusMessages: const {
        404: 'Pengaturan jam belum tersedia di server. Hubungi pengelola.',
        429: 'Terlalu banyak perubahan. Coba lagi sebentar lagi.',
      },
    );
    try {
      return AttendanceSchedule.fromResponse(response, requireSchedule: true);
    } on FormatException {
      throw const ServiceFailure(
        'Jadwal dari server tidak lengkap. Muat ulang.',
      );
    }
  }

  /// Mengaktifkan area baru dalam satu langkah; area lama dicatat server.
  @override
  Future<AdminOffice> activateAdminOffice(OfficeAreaDraft draft) async =>
      AdminOffice.fromJson(
        await _request(
          'PUT',
          '/admin/office',
          data: draft.toJson(),
          statusMessages: const {
            429: 'Terlalu banyak perubahan. Coba lagi sebentar lagi.',
          },
        ),
      );

  /// Pengajuan izin/sakit milik peserta yang sedang masuk.
  Future<List<LeaveRequest>> loadLeave() async =>
      LeaveRequest.listFrom((await _request('GET', '/leave'))['requests']);

  /// Kirim izin/sakit (multipart). Lampiran opsional untuk izin, wajib untuk
  /// sakit; server memeriksa ulang semua aturan.
  Future<LeaveRequest> submitLeave(LeaveDraft draft) async {
    final request = http.MultipartRequest('POST', _url('/leave'))
      ..fields.addAll({
        'type': draft.type.api,
        'startDate': leaveApiDate(draft.startDate),
        'endDate': leaveApiDate(draft.endDate),
        if (draft.reason.trim().isNotEmpty) 'reason': draft.reason.trim(),
        if (draft.note.trim().isNotEmpty) 'note': draft.note.trim(),
      });
    final bytes = draft.attachment;
    if (bytes != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'attachment',
          bytes,
          filename: draft.attachmentName ?? 'lampiran.jpg',
        ),
      );
    }
    final leave = LeaveRequest.tryParse(
      _json(
        await _dispatch(
          request,
          statusMessages: const {
            413: 'Lampiran terlalu besar. Maksimal 5 MB.',
            429: 'Terlalu banyak pengajuan. Coba lagi sebentar lagi.',
          },
        ),
      ),
    );
    if (leave == null) {
      throw const ServiceFailure('Respons server tidak valid. Coba kembali.');
    }
    return leave;
  }

  @override
  Future<LeaveDay> adminLeave(DateTime date) async => LeaveDay.fromJson(
    await _request('GET', '/admin/leave', query: {'date': apiDate(date)}),
  );

  @override
  Future<LeaveRequest> markLeaveSeen(String id) async {
    final leave = LeaveRequest.tryParse(
      await _request('POST', '/admin/leave/${_leaveId(id)}/seen'),
    );
    if (leave == null) {
      throw const ServiceFailure('Respons server tidak valid. Coba kembali.');
    }
    return leave;
  }

  @override
  Future<LeaveAttachment> leaveAttachment(String id) async {
    final response = await _dispatch(
      _plain('GET', '/admin/leave/${_leaveId(id)}/attachment'),
    );
    final mime = (response.headers['content-type'] ?? '').split(';').first;
    if (!{'image/jpeg', 'image/png', 'application/pdf'}.contains(mime)) {
      throw const ServiceFailure('Lampiran tidak dapat ditampilkan.');
    }
    return LeaveAttachment(bytes: response.bodyBytes, mime: mime);
  }

  /// Tautan unduh bertanda tangan (berlaku singkat), dibuka di peramban.
  @override
  Future<Uri> leaveDownloadLink(String id) async => _sameHost(
    (await _request(
      'POST',
      '/admin/leave/${_leaveId(id)}/attachment-link',
    ))['url'],
  );

  String _leaveId(String id) {
    if (!RegExp(r'^\d+$').hasMatch(id)) {
      throw const ServiceFailure('Pengajuan tidak ditemukan.');
    }
    return id;
  }

  Uri _sameHost(Object? url) {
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

  /// Khusus uji lokal end-to-end: memakai token sesi yang dibuat seeder
  /// tanpa login Google (yang tidak dapat dijalankan di mesin uji).
  @visibleForTesting
  void useSessionForTesting(String token) => _sessionToken = token;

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

  Uri _url(String path, [Map<String, String>? query]) {
    final endpoint = _endpoint;
    if (endpoint == null) {
      throw const ServiceFailure('Alamat API SI-MELAYUR belum dikonfigurasi.');
    }
    final basePath = endpoint.path.replaceFirst(RegExp(r'/+$'), '');
    return endpoint.replace(path: '$basePath$path', queryParameters: query);
  }

  http.Request _plain(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? query,
  }) {
    final request = http.Request(method, _url(path, query));
    if (data != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    return request;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? data,
    Map<String, String>? query,
    bool public = false,
    Map<int, String> statusMessages = const {},
  }) async => _json(
    await _dispatch(
      _plain(method, path, data: data, query: query),
      public: public,
      statusMessages: statusMessages,
    ),
  );

  Map<String, dynamic> _json(http.Response response) {
    try {
      final dynamic decoded = _isJson(response)
          ? jsonDecode(response.body)
          : null;
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // Ditangani di bawah.
    }
    throw const ServiceFailure('Respons server tidak valid. Coba kembali.');
  }

  static bool _isJson(http.Response response) =>
      response.headers['content-type']?.contains('application/json') == true;

  /// Kirim permintaan dengan token sesi; status selain 200/201 menjadi
  /// [ServiceFailure] dengan pesan dari server bila ada.
  Future<http.Response> _dispatch(
    http.BaseRequest request, {
    bool public = false,
    Map<int, String> statusMessages = const {},
  }) async {
    final token = _sessionToken;
    if (!public && token == null) {
      throw const ServiceFailure('Silakan masuk kembali.', sessionEnded: true);
    }
    request
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (!public) request.headers['Authorization'] = 'Bearer $token';

    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const ServiceFailure(
        'Server belum merespons. Muat ulang riwayat sebelum mencoba kembali.',
      );
    } on http.ClientException {
      throw const ServiceFailure(
        'Server belum dapat dihubungi. Periksa koneksi dan coba kembali.',
      );
    }
    if (response.statusCode == 200 || response.statusCode == 201) {
      return response;
    }
    dynamic decoded;
    try {
      decoded = _isJson(response) ? jsonDecode(response.body) : null;
    } on FormatException {
      decoded = null;
    }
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
}
