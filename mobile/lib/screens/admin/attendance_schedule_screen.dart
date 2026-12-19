import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../services/attendance_schedule.dart';
import '../../services/laravel_gateway.dart' show ServiceFailure;
import 'admin_theme.dart';
import 'admin_widgets.dart';
import 'office_area_screen.dart' show OfficeBottomBar, OfficePrimaryButton;

class AttendanceScheduleScreen extends StatefulWidget {
  const AttendanceScheduleScreen({
    super.key,
    required this.source,
    required this.onSessionEnded,
  });

  final AdminScheduleSource source;
  final ValueChanged<String> onSessionEnded;

  @override
  State<AttendanceScheduleScreen> createState() =>
      _AttendanceScheduleScreenState();
}

class _AttendanceScheduleScreenState extends State<AttendanceScheduleScreen> {
  AttendanceSchedule? _current, _draft;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _draft = null;
      _error = null;
    });
    try {
      final active = await widget.source.adminSchedule();
      if (mounted) setState(() => _current = _draft = active);
    } catch (error) {
      _handleError(error);
    }
  }

  void _handleError(Object error) {
    if (!mounted) return;
    if (error is ServiceFailure && error.sessionEnded) {
      widget.onSessionEnded(error.message);
      return;
    }
    setState(() {
      _saving = false;
      _error = error is ServiceFailure ? error.message : 'Jadwal belum dapat dikonfirmasi. Muat ulang untuk memeriksa jam yang berlaku.';
    });
  }

  Future<void> _pick(String field, String label, String value) async {
    final parts = value.split('.');
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(parts[0]),
        minute: int.parse(parts[1]),
      ),
      initialEntryMode: TimePickerEntryMode.input,
      helpText: '$label (WIB)',
      hourLabelText: 'Jam',
      minuteLabelText: 'Menit',
      errorInvalidText: 'Masukkan jam yang valid',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) => Theme(
        data: adminTheme,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        ),
      ),
    );
    if (!mounted || time == null) return;
    final hhmm =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    setState(() {
      _draft = AttendanceSchedule.fromResponse({
        'schedule': {..._draft!.toJson(), field: hhmm},
      }, requireSchedule: true);
    });
  }

  Future<void> _confirm(AttendanceSchedule draft) async {
    final apply = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: adminTheme,
        child: AlertDialog(
          title: const Text('Terapkan jam baru?'),
          scrollable: true,
          content: Text(
            'Masuk mulai ${draft.checkInOpens} WIB\n'
            'Tepat waktu hingga ${draft.checkInDeadline} WIB\n'
            'Pulang ${draft.checkOutOpens}–${draft.checkOutCloses} WIB\n\n'
            'Jadwal langsung berlaku untuk presensi berikutnya. Status yang sudah tercatat tetap sama.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Terapkan'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || apply != true) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.source.saveSchedule(draft);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      _handleError(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final validation = draft?.validationError;
    final canSave =
        draft != null &&
        !_saving &&
        validation == null &&
        !mapEquals(draft.toJson(), _current?.toJson());
    return Theme(
      data: adminTheme,
      child: PopScope(
        canPop: !_saving,
        child: Scaffold(
          appBar: AppBar(title: const Text('Jam Presensi')),
          body: SafeArea(
            child: draft == null
                ? _error == null
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            AdminPlaceholder(
                              icon: Icons.schedule_rounded,
                              title: 'Jadwal belum dimuat',
                              message: _error!,
                              error: true,
                              onRetry: _load,
                            ),
                          ],
                        )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    children: [
                      const Text(
                        'Semua jam mengikuti waktu server (WIB).',
                        style: TextStyle(color: AdminColors.muted),
                      ),
                      _section('Presensi masuk', [
                        _row('checkInOpens', 'Mulai masuk', draft.checkInOpens),
                        _row(
                          'checkInDeadline',
                          'Batas tepat waktu',
                          draft.checkInDeadline,
                        ),
                      ]),
                      if (validation == null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                          child: Text(
                            draft.lastCheckIn == draft.checkInDeadline
                                ? 'Tidak ada waktu tambahan untuk masuk terlambat.'
                                : 'Setelah ${draft.checkInDeadline}, peserta masih bisa masuk hingga ${draft.lastCheckIn} WIB dengan status terlambat.',
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: AdminColors.muted,
                            ),
                          ),
                        ),
                      _section('Presensi pulang', [
                        _row(
                          'checkOutOpens',
                          'Mulai pulang',
                          draft.checkOutOpens,
                        ),
                        _row(
                          'checkOutCloses',
                          'Batas pulang',
                          draft.checkOutCloses,
                        ),
                      ]),
                      const SizedBox(height: 12),
                      if (validation != null)
                        Text(
                          validation,
                          style: const TextStyle(color: AdminColors.danger),
                        )
                      else
                        Text(
                          'Pengingat pulang peserta mengikuti jam ${draft.checkOutOpens} WIB.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AdminColors.muted,
                          ),
                        ),
                    ],
                  ),
          ),
          bottomNavigationBar: draft == null
              ? null
              : OfficeBottomBar(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_error != null) ...[
                        Text(
                          _error!,
                          style: const TextStyle(color: AdminColors.danger),
                        ),
                        TextButton(
                          onPressed: _load,
                          child: const Text('Muat ulang jadwal'),
                        ),
                      ],
                      OfficePrimaryButton(
                        label: 'Simpan perubahan',
                        busy: _saving,
                        onPressed: canSave ? () => _confirm(draft) : null,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 24),
      Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 16,
          color: AdminColors.navy,
        ),
      ),
      const SizedBox(height: 10),
      AdminCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            rows.first,
            const Divider(height: 1, indent: 16, endIndent: 16),
            rows.last,
          ],
        ),
      ),
    ],
  );

  Widget _row(String field, String label, String value) => ListTile(
    key: ValueKey(field),
    onTap: _saving ? null : () => _pick(field, label, value),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    title: Text(
      label,
      style: const TextStyle(fontSize: 14, color: AdminColors.navy),
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFeatures: [FontFeature.tabularFigures()],
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AdminColors.ocean,
          ),
        ),
        const SizedBox(width: 10),
        const Icon(Icons.edit_outlined, color: AdminColors.ocean, size: 18),
      ],
    ),
  );
}
