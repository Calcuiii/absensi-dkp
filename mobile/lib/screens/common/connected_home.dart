import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/leave.dart';
import '../../services/device_location.dart';
import '../../services/geofence.dart';
import '../../services/attendance_reminders.dart';
import '../../services/attendance_schedule.dart';
import '../../services/laravel_gateway.dart';
import '../../services/reminder_notifications.dart';
import '../admin/admin_login_screen.dart';
import '../admin/admin_shell.dart';
import '../participant/connected_dashboard.dart';
import 'login_screen.dart';

class ConnectedHome extends StatefulWidget {
  const ConnectedHome({
    super.key,
    this.gateway,
    this.watchLocation,
    this.reminders,
  });
  final LaravelGateway? gateway;

  /// Pengingat presensi lokal; bawaan memakai notifikasi HP.
  final ReminderController? reminders;

  /// Sumber lokasi; bawaan GPS perangkat. Diganti di pengujian.
  final DeviceFixStream? watchLocation;

  @override
  State<ConnectedHome> createState() => _ConnectedHomeState();
}

class _ConnectedHomeState extends State<ConnectedHome> {
  late final _gateway = widget.gateway ?? LaravelGateway();
  late final _reminders = widget.reminders ?? ReminderController();
  Map<String, dynamic>? _access;
  Map<String, dynamic>? _office;
  AttendanceSchedule _schedule = const AttendanceSchedule();
  List<Map<String, dynamic>> _records = [];
  List<LeaveRequest> _leaves = [];
  bool _canSubmitLeave = false;
  bool _historyLoaded = false;
  DeviceFix? _lastFix;
  bool _busy = false;
  String? _error;
  String? _notice;

  /// Pintu masuk yang sedang dibuka: peserta (default) atau Akses Administrator.
  bool _adminDoor = false;

  /// Akun admin mencoba masuk lewat pintu peserta: tampilkan tautan ke pintu admin.
  bool _adminHint = false;

  @override
  void dispose() {
    _gateway.close();
    if (widget.reminders == null) _reminders.dispose();
    super.dispose();
  }

  void _clearAccount() {
    if (_access != null) unawaited(_reminders.clear());
    _access = null;
    _office = null;
    _schedule = const AttendanceSchedule();
    _records = [];
    _leaves = [];
    _canSubmitLeave = false;
    _historyLoaded = false;
    _lastFix = null;
  }

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (error is ServiceFailure && error.sessionEnded) _clearAccount();
        _error = switch (error) {
          ServiceFailure failure => failure.message,
          TimeoutException() =>
            'Lokasi belum ditemukan. Coba dari area terbuka.',
          _ => 'Proses belum berhasil. Silakan coba kembali.',
        };
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    final result = await _gateway.loadAttendance();
    if (!mounted) return;
    final records = result['records'];
    final office = result['office'];
    final leaves = result['leaves'];
    if (records is! List ||
        records.any((record) => record is! Map<String, dynamic>)) {
      throw const ServiceFailure('Riwayat dari server tidak valid.');
    }
    setState(() {
      _records = records.cast<Map<String, dynamic>>();
      _leaves = LeaveRequest.listFrom(leaves);
      _canSubmitLeave = leaves is List;
      _office = office is Map<String, dynamic> ? office : null;
      _schedule = AttendanceSchedule.fromResponse(result);
      _historyLoaded = true;
      if (result['limited'] == true) {
        _notice = 'Menampilkan maksimal 200 catatan hari ini.';
      }
    });
    _syncReminders();
  }

  /// Jadwalkan ulang pengingat dari data presensi dan izin/sakit terbaru.
  void _syncReminders() {
    final access = _access;
    if (access == null || access['role'] == 'admin') return;
    unawaited(
      _reminders.sync(
        ReminderContext.from(
          access: access,
          schedule: _schedule,
          records: _records,
          leaves: _leaves,
        ),
      ),
    );
  }

  /// Kirim izin/sakit dari formulir. Galat diteruskan ke formulir agar
  /// pesannya tampil di sana; sesi yang berakhir menutup akun di belakangnya.
  Future<LeaveRequest> _submitLeave(LeaveDraft draft) async {
    try {
      final leave = await _gateway.submitLeave(draft);
      if (mounted) {
        setState(
          () => _leaves = [
            leave,
            ..._leaves.where((item) => item.id != leave.id),
          ],
        );
        _syncReminders();
      }
      return leave;
    } on ServiceFailure catch (error) {
      if (error.sessionEnded && mounted) setState(_clearAccount);
      rethrow;
    }
  }

  Future<void> _login() => _signInThrough(_gateway.signIn);

  Future<void> _loginWithPassword(String email, String password) =>
      _signInThrough(() => _gateway.loginWithPassword(email, password));

  Future<void> _signInThrough(
    Future<Map<String, dynamic>> Function() signIn,
  ) => _perform(() async {
    final adminDoor = _adminDoor;
    setState(() => _adminHint = false);
    final result = await signIn();
    // Peran ditentukan server. Pintu yang salah: sesi dibatalkan dan token
    // dibuang sebelum tampilan apa pun dibuka.
    final isAdmin = result['role'] == 'admin';
    if (adminDoor != isAdmin) {
      try {
        await _gateway.signOut();
      } catch (_) {
        // Token lokal tetap dihapus oleh signOut walau server tidak terjangkau.
      }
      if (!mounted) return;
      if (adminDoor) {
        throw const ServiceFailure(
          'Akun ini tidak terdaftar sebagai PJ/admin.',
        );
      }
      setState(() => _adminHint = true);
      throw const ServiceFailure(
        'Akun ini akun PJ/admin. Silakan masuk lewat Akses Administrator.',
      );
    }
    if (!mounted) return;
    setState(() => _access = result);
    // Layar admin memuat datanya sendiri dari endpoint monitoring.
    if (!isAdmin) await _refresh();
  });

  void _openDoor(bool admin) {
    if (_busy) return;
    setState(() {
      _adminDoor = admin;
      _adminHint = false;
      _error = null;
    });
  }

  Future<void> _logout() => _perform(() async {
    try {
      await _gateway.signOut();
    } finally {
      if (mounted) {
        setState(() {
          _clearAccount();
          _adminDoor = false;
          _adminHint = false;
        });
      }
    }
  });

  /// Sesi admin berakhir atau aksesnya dicabut saat memuat data monitoring.
  void _adminSessionEnded(String message) {
    if (!mounted || _access == null) return;
    setState(() {
      _clearAccount();
      _adminDoor = true;
      _error = message;
    });
  }

  void _checkTime(String stage) {
    final reason = _schedule.blockedReason(
      _schedule.nowWib(),
      checkingOut: stage == 'checkOut',
    );
    if (reason != null) throw ServiceFailure(reason);
  }

  Future<void> _record(String stage) => _perform(() async {
    // Ambil area terbaru dulu: admin bisa saja baru mengaktifkan area baru.
    await _refresh();
    _checkTime(stage);
    final area = OfficeArea.fromJson(_office);
    if (area == null) {
      throw const ServiceFailure(
        'Area presensi belum disiapkan oleh pengelola.',
      );
    }
    // Tunggu sampai akurasi GPS memenuhi batas server (maks. 20 detik), lalu
    // periksa area dengan aturan yang sama seperti server sebelum mengirim.
    final position = await acquireFix(
      widget.watchLocation ?? watchDeviceLocation,
      area,
    );
    if (mounted) setState(() => _lastFix = position);
    // Menunggu GPS bisa melewati batas waktu. Server memeriksa lagi saat POST.
    _checkTime(stage);
    requireInsideArea(area, position);
    final result = await _gateway.recordAttendance({
      'stage': stage,
      'latitude': position.latitude,
      'longitude': position.longitude,
      'accuracy': position.accuracy,
      'isMocked': position.isMocked,
      'capturedAt': position.capturedAt.millisecondsSinceEpoch,
    });
    if (!mounted) return;
    setState(() {
      _records = [
        result,
        ..._records.where((record) => record['date'] != result['date']),
      ];
      _notice = result['duplicate'] == true
          ? 'Presensi sudah tercatat sebelumnya.'
          : 'Presensi berhasil dicatat oleh server.';
    });
    await _refresh();
  });

  @override
  Widget build(BuildContext context) {
    if (_access == null) {
      if (_adminDoor) {
        return AdminLoginScreen(
          onSignIn: _login,
          onPasswordSignIn: _loginWithPassword,
          onBack: () => _openDoor(false),
          busy: _busy,
          error: _error,
        );
      }
      return LoginScreen(
        onSignIn: _login,
        busy: _busy,
        error: _error,
        onOpenAdmin: () => _openDoor(true),
        adminHint: _adminHint,
      );
    }
    if (_access!['role'] == 'admin') {
      return AdminShell(
        access: _access!,
        source: _gateway,
        busy: _busy,
        error: _error,
        onLogout: _logout,
        onSessionEnded: _adminSessionEnded,
        officeSource: _gateway,
      );
    }
    return ConnectedDashboard(
      access: _access!,
      records: _records,
      leaves: _leaves,
      onSubmitLeave: _canSubmitLeave ? _submitLeave : null,
      office: _office,
      schedule: _schedule,
      historyLoaded: _historyLoaded,
      busy: _busy,
      error: _error,
      notice: _notice,
      onRefresh: () => _perform(_refresh),
      onCheckIn: () => _record('checkIn'),
      onCheckOut: () => _record('checkOut'),
      onLogout: _logout,
      reminders: _reminders,
      lastFix: _lastFix,
      watch: widget.watchLocation,
    );
  }
}
