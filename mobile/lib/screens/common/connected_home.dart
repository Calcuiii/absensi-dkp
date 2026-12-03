import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../services/laravel_gateway.dart';
import '../admin/admin_shell.dart';
import '../participant/connected_dashboard.dart';
import 'login_screen.dart';

class ConnectedHome extends StatefulWidget {
  const ConnectedHome({super.key, this.gateway});
  final LaravelGateway? gateway;

  @override
  State<ConnectedHome> createState() => _ConnectedHomeState();
}

class _ConnectedHomeState extends State<ConnectedHome> {
  late final _gateway = widget.gateway ?? LaravelGateway();
  Map<String, dynamic>? _access;
  Map<String, dynamic>? _office;
  List<Map<String, dynamic>> _records = [];
  DateTime? _attendanceDate;
  bool _historyLoaded = false;
  bool _busy = false;
  String? _error;
  String? _notice;

  @override
  void dispose() {
    _gateway.close();
    super.dispose();
  }

  void _clearAccount() {
    _access = null;
    _office = null;
    _records = [];
    _attendanceDate = null;
    _historyLoaded = false;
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
    final date = result['date'];
    if (records is! List ||
        records.any((record) => record is! Map<String, dynamic>)) {
      throw const ServiceFailure('Riwayat dari server tidak valid.');
    }
    setState(() {
      _records = records.cast<Map<String, dynamic>>();
      _attendanceDate = date is String ? DateTime.tryParse(date) : null;
      _office = office is Map<String, dynamic> ? office : null;
      _historyLoaded = true;
      if (result['limited'] == true) {
        _notice = 'Menampilkan maksimal 200 catatan hari ini.';
      }
    });
  }

  Future<void> _login() => _perform(() async {
    final result = await _gateway.signIn();
    if (!mounted) return;
    setState(() => _access = result);
    await _refresh();
  });

  Future<void> _logout() => _perform(() async {
    try {
      await _gateway.signOut();
    } finally {
      if (mounted) setState(_clearAccount);
    }
  });

  Future<void> _record(String stage) => _perform(() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ServiceFailure(
        'Aktifkan layanan lokasi perangkat terlebih dahulu.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever ||
        permission == LocationPermission.denied) {
      throw const ServiceFailure(
        'Izinkan akses lokasi melalui pengaturan aplikasi.',
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    final result = await _gateway.recordAttendance({
      'stage': stage,
      'latitude': position.latitude,
      'longitude': position.longitude,
      'accuracy': position.accuracy,
      'isMocked': position.isMocked,
      'capturedAt': position.timestamp.millisecondsSinceEpoch,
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
      return LoginScreen(onSignIn: _login, busy: _busy, error: _error);
    }
    if (_access!['role'] == 'admin') {
      return AdminShell(
        access: _access!,
        records: _records,
        date: _attendanceDate,
        historyLoaded: _historyLoaded,
        busy: _busy,
        error: _error,
        notice: _notice,
        onRefresh: () => _perform(_refresh),
        onLogout: _logout,
      );
    }
    return ConnectedDashboard(
      access: _access!,
      records: _records,
      office: _office,
      historyLoaded: _historyLoaded,
      busy: _busy,
      error: _error,
      notice: _notice,
      onRefresh: () => _perform(_refresh),
      onCheckIn: () => _record('checkIn'),
      onCheckOut: () => _record('checkOut'),
      onLogout: _logout,
    );
  }
}
