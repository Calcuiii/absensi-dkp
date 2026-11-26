import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/desk_widgets.dart';
import 'attendance_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _checkIn;
  String? _checkOut;

  DateTime get _nowWib => DateTime.now().toUtc().add(const Duration(hours: 7));

  Future<void> _openAttendance(AttendanceType type) async {
    final recorded = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AttendanceScreen(stage: type)),
    );
    if (!mounted || recorded != true) return;

    final time = DateFormat('HH.mm').format(_nowWib);
    setState(() {
      if (type == AttendanceType.checkIn) {
        _checkIn = time;
      } else {
        _checkOut = time;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final next = _checkIn == null
        ? AttendanceType.checkIn
        : AttendanceType.checkOut;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 25, 22, 30),
              children: [
                DeskHeading(
                  title: 'Presensi hari ini',
                  detail: participant.name,
                ),
                const SizedBox(height: 23),
                AttendanceJournal(
                  date: '${attendanceDate(_nowWib)} • WIB',
                  checkIn: _checkIn,
                  checkOut: _checkOut,
                  action: _checkOut == null
                      ? ElevatedButton.icon(
                          onPressed: () => _openAttendance(next),
                          icon: Icon(
                            _checkIn == null
                                ? Icons.login_rounded
                                : Icons.logout_rounded,
                          ),
                          label: Text(
                            _checkIn == null
                                ? 'Presensi Masuk'
                                : 'Presensi Pulang',
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 30),
                Semantics(
                  header: true,
                  child: Text('Lokasi magang', style: type.titleMedium),
                ),
                const SizedBox(height: 11),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.ocean,
                  ),
                  title: Text(participant.placement),
                  subtitle: const Text('Jam kerja contoh 07.30–15.30 WIB'),
                ),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  'Lokasi diperiksa saat kamu mencatat presensi.',
                  style: type.bodyMedium?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
