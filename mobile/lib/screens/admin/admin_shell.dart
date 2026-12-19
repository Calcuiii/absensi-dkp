import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/admin_attendance.dart';
import '../../models/admin_office.dart';
import '../../models/leave.dart';
import '../../services/attendance_schedule.dart';
import '../../services/device_location.dart';
import '../../services/laravel_gateway.dart' show ServiceFailure;
import 'admin_profile_screen.dart';
import 'admin_theme.dart';
import 'admin_widgets.dart';
import 'attendance_data_screen.dart';
import 'attendance_schedule_screen.dart';
import 'dashboard_screen.dart';
import 'leave_admin.dart';
import 'office_area_screen.dart';
import 'participant_detail_screen.dart';

/// Membuka tautan unduhan di aplikasi luar (peramban). Dapat diganti saat tes.
typedef LinkOpener = Future<bool> Function(Uri uri);

Future<bool> _openExternally(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    required this.access,
    required this.source,
    required this.onLogout,
    this.onSessionEnded,
    this.busy = false,
    this.error,
    this.openLink = _openExternally,
    this.officeSource,
    this.locate = readDeviceLocation,
  });

  final Map<String, dynamic> access;
  final AdminDataSource source;
  final VoidCallback onLogout;

  /// Sesi berakhir atau akses admin dicabut: kembali ke layar masuk.
  final ValueChanged<String>? onSessionEnded;
  final bool busy;
  final String? error;
  final LinkOpener openLink;

  /// Pengaturan Area Presensi; kosong berarti barisnya disembunyikan di Profil.
  final AdminOfficeSource? officeSource;
  final DeviceLocator locate;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;
  RosterView _today = const RosterView(loading: true);

  /// Tanggal pilihan di Data Presensi; null berarti hari ini.
  DateTime? _pickedDate;
  RosterView _picked = const RosterView();
  bool _exporting = false;

  /// Dinaikkan saat Data Presensi dimuat ulang agar daftar izin/sakit ikut.
  int _leaveReload = 0;

  AdminOffice? _office;

  @override
  void initState() {
    super.initState();
    _loadToday();
    _loadOffice();
  }

  /// Area aktif untuk subjudul di Profil; galat cukup membuat subjudul umum.
  Future<void> _loadOffice() async {
    final source = widget.officeSource;
    if (source == null) return;
    try {
      final office = await source.adminOffice();
      if (mounted) setState(() => _office = office);
    } catch (_) {
      // Layar Area Presensi menampilkan galatnya sendiri.
    }
  }

  void _openOfficeArea() {
    final source = widget.officeSource;
    if (source == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OfficeAreaScreen(
          source: source,
          initial: _office,
          locate: widget.locate,
          onChanged: (office) => setState(() => _office = office),
          onSessionEnded: (message) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            widget.onSessionEnded?.call(message);
          },
        ),
      ),
    );
  }

  Future<void> _openSchedule(AdminScheduleSource source) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendanceScheduleScreen(
          source: source,
          onSessionEnded: (message) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            widget.onSessionEnded?.call(message);
          },
        ),
      ),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Jam presensi baru sudah berlaku.')),
    );
    _loadToday();
    if (_pickedDate != null) _loadPicked(_pickedDate!);
  }

  String _failure(Object error) {
    if (error is ServiceFailure) {
      if (error.sessionEnded) widget.onSessionEnded?.call(error.message);
      return error.message;
    }
    return 'Data presensi belum dapat dimuat. Coba kembali.';
  }

  Future<void> _loadToday() async {
    setState(() => _today = RosterView(roster: _today.roster, loading: true));
    try {
      final roster = await widget.source.adminRoster(null);
      if (mounted) setState(() => _today = RosterView(roster: roster));
    } catch (error) {
      final message = _failure(error);
      if (mounted) {
        setState(
          () => _today = RosterView(roster: _today.roster, error: message),
        );
      }
    }
  }

  Future<void> _loadPicked(DateTime date) async {
    final futureDate = date.isAfter(_todayDate);
    setState(() {
      _pickedDate = date;
      _picked = RosterView(loading: !futureDate);
    });
    if (futureDate) return;
    try {
      final roster = await widget.source.adminRoster(date);
      if (mounted && _pickedDate == date) {
        setState(() => _picked = RosterView(roster: roster));
      }
    } catch (error) {
      final message = _failure(error);
      if (mounted && _pickedDate == date) {
        setState(() => _picked = RosterView(error: message));
      }
    }
  }

  RosterView get _dataView => _pickedDate == null ? _today : _picked;

  DateTime get _todayDate =>
      _today.roster?.date ?? DateUtils.dateOnly(DateTime.now());

  DateTime get _dataDate => _pickedDate ?? _todayDate;

  Future<void> _refreshData() {
    setState(() => _leaveReload++);
    return _pickedDate == null ? _loadToday() : _loadPicked(_pickedDate!);
  }

  Future<void> _pickDate() async {
    final today = _todayDate;
    final supportsUpcomingLeave =
        widget.source is LeaveAdminSource &&
        _today.roster?.permissionsTracked == true;
    final lastDate = supportsUpcomingLeave
        ? DateUtils.addDaysToDate(today, leaveAdvanceDays)
        : today;
    final picked = await showDatePicker(
      context: context,
      currentDate: today,
      initialDate: _dataDate.isAfter(lastDate) ? today : _dataDate,
      firstDate: DateTime(2020),
      lastDate: lastDate,
      helpText: supportsUpcomingLeave
          ? 'Pilih tanggal presensi atau izin/sakit'
          : 'Pilih tanggal presensi',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    if (DateUtils.isSameDay(picked, today)) {
      setState(() => _pickedDate = null);
      await _loadToday();
    } else {
      await _loadPicked(picked);
    }
  }

  Future<void> _export() async {
    if (_exporting) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);
    try {
      final uri = await widget.source.adminExportLink(_dataDate);
      final opened = await widget.openLink(uri);
      if (!opened) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Peramban untuk mengunduh tidak dapat dibuka.'),
          ),
        );
      }
    } catch (error) {
      final message = _failure(error);
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _openDetail(AdminParticipantRow row, DateTime date) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ParticipantDetailScreen(
          row: row,
          date: date,
          source: widget.source,
          onSessionEnded: (message) {
            Navigator.of(context).popUntil((route) => route.isFirst);
            widget.onSessionEnded?.call(message);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.error;
    final futureDate = _dataDate.isAfter(_todayDate);
    final tracksLeave =
        (futureDate ? _today.roster : _dataView.roster)?.permissionsTracked ==
        true;
    return Theme(
      data: adminTheme,
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _index,
                children: [
                  AdminDashboardScreen(
                    view: _today,
                    onRefresh: _loadToday,
                    onOpenDetail: _openDetail,
                  ),
                  AttendanceDataScreen(
                    view: _dataView,
                    date: _dataDate,
                    futureDate: futureDate,
                    exporting: _exporting,
                    onPickDate: _pickDate,
                    onRefresh: _refreshData,
                    onExport: _export,
                    onOpenDetail: _openDetail,
                    leaveSection: switch (widget.source) {
                      final LeaveAdminSource source when tracksLeave =>
                        LeaveAdminSection(
                          key: ValueKey((_dataDate, _leaveReload)),
                          source: source,
                          date: _dataDate,
                          openLink: widget.openLink,
                          onSessionEnded: widget.onSessionEnded,
                        ),
                      _ => null,
                    },
                  ),
                  AdminProfileScreen(
                    name:
                        '${widget.access['name'] ?? widget.access['email'] ?? 'Admin / PJ'}',
                    email: widget.access['email'] as String?,
                    busy: widget.busy,
                    onLogout: widget.onLogout,
                    officeSubtitle: _office == null
                        ? null
                        : officeSummary(_office!),
                    onOpenOfficeArea: widget.officeSource == null
                        ? null
                        : _openOfficeArea,
                    onOpenSchedule: switch (widget.source) {
                      final AdminScheduleSource source => () => _openSchedule(
                        source,
                      ),
                      _ => null,
                    },
                  ),
                ],
              ),
            ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Semantics(
                  liveRegion: true,
                  child: AdminCard(
                    child: Text(
                      message,
                      style: const TextStyle(color: AdminColors.danger),
                    ),
                  ),
                ),
              ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Ringkasan',
            ),
            NavigationDestination(
              icon: Icon(Icons.fact_check_outlined),
              selectedIcon: Icon(Icons.fact_check),
              label: 'Data Presensi',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
