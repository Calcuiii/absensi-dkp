import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/desk_widgets.dart';
import '../../widgets/samudra_widgets.dart';
import 'attendance_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onOpenProfile, this.onOpenHistory});

  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenHistory;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _overlap = 68.0;

  String? _checkIn;
  String? _checkOut;
  late DateTime _now = nowWib();
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = nowWib());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _openAttendance(AttendanceType type) async {
    final recorded = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AttendanceScreen(stage: type)),
    );
    if (!mounted || recorded != true) return;

    final time = DateFormat('HH.mm').format(nowWib());
    setState(() {
      if (type == AttendanceType.checkIn) {
        _checkIn = time;
      } else {
        _checkOut = time;
      }
    });
  }

  String get _greeting {
    final hour = _now.hour;
    if (hour < 11) return 'Selamat pagi,';
    if (hour < 15) return 'Selamat siang,';
    if (hour < 18) return 'Selamat sore,';
    return 'Selamat malam,';
  }

  /// "Jam masuk 07.30 WIB · 6 menit lagi" atau padanannya untuk pulang.
  String get _scheduleLine {
    final current = _now.hour * 60 + _now.minute;
    final checkingOut = _checkIn != null;
    final target = checkingOut ? kCheckOutTime : kCheckInDeadline;
    final label = checkingOut ? 'Jam pulang' : 'Jam masuk';
    final base = '$label ${formatMinutes(target)} WIB';
    if (_checkOut != null) return 'Presensi hari ini sudah lengkap';
    final diff = target - current;
    if (diff > 0 && diff <= 180) {
      final hours = diff ~/ 60;
      final minutes = diff % 60;
      final left = hours > 0 ? '$hours jam $minutes menit' : '$minutes menit';
      return '$base · $left lagi';
    }
    if (diff < 0 && !checkingOut) return '$base · lewat ${-diff} menit';
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final next = _checkIn == null
        ? AttendanceType.checkIn
        : AttendanceType.checkOut;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SamudraHeader(
            waves: true,
            rings: const [90, 60],
            ringOffset: const Offset(50, 40),
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 92),
            child: _header(),
          ),
          OverlapBody(
            overlap: _overlap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _attendanceCard(next),
                  const SizedBox(height: 22),
                  SectionHeader(
                    title: '${monthName(_now.month)} ini',
                    action: 'Lihat riwayat',
                    onAction: widget.onOpenHistory,
                  ),
                  const SizedBox(height: 6),
                  _recapCard(),
                  const SizedBox(height: 12),
                  _periodCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Semantics(
            button: widget.onOpenProfile != null,
            label: 'Buka profil',
            child: GestureDetector(
              onTap: widget.onOpenProfile,
              child: InitialsAvatar(
                name: participant.name,
                size: 40,
                radius: 12,
                background: AppColors.cyanLight,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting,
                  style: const TextStyle(
                    color: AppColors.headerMuted,
                    fontSize: 13,
                  ),
                ),
                Text(
                  participant.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          HeaderIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifikasi',
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Belum ada notifikasi baru.')),
            ),
          ),
        ],
      ),
      const SizedBox(height: 28),
      Text(
        attendanceDate(_now).toUpperCase(),
        style: const TextStyle(
          color: AppColors.cyanLight,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
        ),
      ),
      const SizedBox(height: 4),
      Semantics(
        label: 'Pukul ${DateFormat('HH.mm').format(_now)} WIB',
        child: ExcludeSemantics(
          child: Text(
            DateFormat('HH.mm').format(_now),
            style: const TextStyle(
              fontSize: 56,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.6,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        _scheduleLine,
        style: const TextStyle(color: AppColors.headerMuted, fontSize: 14),
      ),
    ],
  );

  Widget _attendanceCard(AttendanceType next) => FloatingCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _TimeTile(label: 'Masuk', time: _checkIn),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TimeTile(label: 'Pulang', time: _checkOut),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_checkOut == null)
          FilledButton.icon(
            onPressed: () => _openAttendance(next),
            icon: const Icon(Icons.location_on_outlined, size: 22),
            label: Text(
              _checkIn == null ? 'Presensi Masuk' : 'Presensi Pulang',
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_rounded, color: AppColors.success),
                SizedBox(width: 8),
                Text(
                  'Presensi hari ini lengkap',
                  style: TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _recapCard() {
    const recap = monthlyRecap;
    final percent = (recap.attendanceRate * 100).round();
    return SurfaceCard(
      child: Row(
        children: [
          RingProgress(
            value: recap.attendanceRate,
            label: '$percent%',
            semanticsLabel: 'Kehadiran $percent persen',
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: [
                ValueRow(label: 'Hadir tepat waktu', value: '${recap.onTime}'),
                const SizedBox(height: 8),
                ValueRow(
                  label: 'Terlambat',
                  value: '${recap.late}',
                  valueColor: AppColors.lateAccent,
                ),
                const SizedBox(height: 8),
                ValueRow(
                  label: 'Izin / sakit',
                  value: '${recap.excused}',
                  valueColor: AppColors.link,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _periodCard() {
    final today = DateTime(_now.year, _now.month, _now.day);
    final total = participantEnd.difference(participantStart).inDays + 1;
    final day = (today.difference(participantStart).inDays + 1).clamp(0, total);
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueRow(
            label: 'Periode magang',
            value: 'Hari ke-$day dari $total',
            valueColor: AppColors.muted,
            bold: false,
          ),
          const SizedBox(height: 10),
          ProgressBar(
            value: day / total,
            semanticsLabel: 'Hari ke-$day dari $total',
          ),
          const SizedBox(height: 10),
          Text(
            'Berakhir ${participant.endDate} · PJ ${participant.supervisor}',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({required this.label, required this.time});

  final String label;
  final String? time;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Semantics(
      label: '$label ${time ?? 'belum tercatat'}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CapsLabel(label),
            const SizedBox(height: 4),
            Text(
              time ?? '--.--',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: time == null ? AppColors.faint : AppColors.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
