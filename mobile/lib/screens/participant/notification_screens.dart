import 'package:flutter/material.dart';

import '../../services/attendance_reminders.dart';
import '../../services/reminder_notifications.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_widgets.dart';
import '../../widgets/leave_widgets.dart';

const _red = Color(0xFFC2452F);
const _redBg = Color(0xFFFDE7E2);
const _redBorder = Color(0xFFF3B7AA);
const _soft = Color(0xFF6A7A93);
const _rowLine = Color(0xFFE6EDF8);

/// Kotak ikon kecil bergradasi atau berwarna lembut.
class _IconTile extends StatelessWidget {
  const _IconTile(this.icon, {this.size = 34, this.tone});

  final IconData icon;
  final double size;

  /// Null: gradasi biru dengan ikon putih. Selain itu (latar, ikon).
  final (Color, Color)? tone;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .36),
      color: tone?.$1,
      gradient: tone == null
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.accentStart, AppColors.accentEnd],
            )
          : null,
    ),
    child: Icon(icon, size: size * .52, color: tone?.$2 ?? AppColors.white),
  );
}

/// Sakelar bergradasi sesuai papan desain.
class _GradientSwitch extends StatelessWidget {
  const _GradientSwitch({
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 46,
            height: 28,
            padding: const EdgeInsets.all(3),
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              color: value ? null : const Color(0xFFD3DEF0),
              gradient: value && enabled
                  ? const LinearGradient(
                      colors: [AppColors.accentStart, AppColors.accentEnd],
                    )
                  : null,
            ),
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: enabled ? AppColors.white : const Color(0xFFF3F6FC),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title, {this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      RoundIconButton(
        icon: Icons.chevron_left_rounded,
        tooltip: 'Kembali',
        iconSize: 24,
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: AppColors.muted,
      ),
    ),
  );
}

/// Kartu peringatan bila izin notifikasi HP belum diberikan.
class _PermissionCard extends StatelessWidget {
  const _PermissionCard(this.controller);

  final ReminderController controller;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: GlassCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          const _IconTile(
            Icons.notifications_off_outlined,
            tone: (AppColors.glassWarningBg, AppColors.glassWarningText),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Notifikasi HP belum diizinkan, jadi pengingat tidak muncul.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GradientPillButton(
            key: const ValueKey('notif-allow'),
            label: 'Izinkan',
            height: 38,
            fontSize: 12.5,
            onPressed: controller.requestPermission,
          ),
        ],
      ),
    ),
  );
}

/// Lembar ajakan sekali setelah login pertama.
Future<void> showReminderInvite(
  BuildContext context,
  ReminderController controller,
) async {
  final enable = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => _InviteSheet(
      deadline: controller.context.deadline,
      checkOutOpens: controller.context.schedule.checkOutOpens,
    ),
  );
  await controller.answerInvite(enable: enable == true);
}

class _InviteSheet extends StatelessWidget {
  const _InviteSheet({required this.deadline, required this.checkOutOpens});

  final String deadline;
  final String checkOutOpens;

  @override
  Widget build(BuildContext context) {
    Widget point(IconData icon, String text, {(Color, Color)? tone}) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          _IconTile(icon, size: 30, tone: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33142E78),
              blurRadius: 30,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD3DEF0),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const _IconTile(Icons.notifications_active_rounded, size: 52),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              child: const Text(
                'Aktifkan pengingat presensi?',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.3,
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Supaya tidak terlewat presensi. Hanya di hari kerja selama '
              'periode magang.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            point(Icons.login_rounded, 'Sebelum batas masuk $deadline'),
            point(
              Icons.schedule_rounded,
              'Kalau belum presensi lewat dari $deadline',
              tone: (_redBg, _red),
            ),
            point(
              Icons.logout_rounded,
              'Waktunya presensi pulang, $checkOutOpens',
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: GradientPillButton(
                key: const ValueKey('notif-invite-enable'),
                label: 'Aktifkan',
                height: 54,
                onPressed: () => Navigator.pop(context, true),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: TextButton(
                key: const ValueKey('notif-invite-later'),
                onPressed: () => Navigator.pop(context, false),
                child: const Text(
                  'Nanti saja',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const Text(
              'Bisa diubah kapan saja di Profil → Pengaturan notifikasi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _soft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pengaturan notifikasi (Profil → Pengaturan notifikasi).
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key, required this.controller});

  final ReminderController controller;

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen>
    with WidgetsBindingObserver {
  ReminderController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _c.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Kembali dari pengaturan HP: periksa lagi izin notifikasi.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _c.refreshPermission();
  }

  Widget _row({
    required IconData icon,
    (Color, Color)? tone,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
    bool divider = true,
    Widget? extra,
    Key? key,
  }) => Container(
    key: key,
    padding: const EdgeInsets.symmetric(vertical: 6),
    decoration: BoxDecoration(
      border: divider ? const Border(top: BorderSide(color: _rowLine)) : null,
    ),
    child: Row(
      children: [
        Opacity(
          opacity: onChanged == null ? .5 : 1,
          child: _IconTile(icon, tone: tone),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: onChanged == null ? _soft : AppColors.ink,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _soft,
                  ),
                ),
                ?extra,
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _GradientSwitch(value: value, onChanged: onChanged, label: title),
      ],
    ),
  );

  Widget _leadPills(ReminderSettings s) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final minutes in ReminderSettings.leadChoices)
          Semantics(
            button: true,
            selected: s.leadMinutes == minutes,
            label: '$minutes menit sebelum batas',
            excludeSemantics: true,
            child: InkWell(
              key: ValueKey('notif-lead-$minutes'),
              borderRadius: BorderRadius.circular(99),
              onTap: () => _c.update(s.copyWith(leadMinutes: minutes)),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: s.leadMinutes == minutes
                      ? AppColors.accentEnd
                      : AppColors.glassTint,
                ),
                child: Text(
                  '$minutes mnt',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: s.leadMinutes == minutes
                        ? AppColors.white
                        : AppColors.muted,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _card(List<Widget> rows) => GlassCard(
    radius: 24,
    color: const Color(0xD9FFFFFF),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    child: Column(children: rows),
  );

  @override
  Widget build(BuildContext context) => GlassBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _c,
          builder: (context, _) {
            final s = _c.settings;
            final deadline = _c.context.deadline;
            final missedAt = _missedTime(deadline);
            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
              children: [
                const _Header('Pengaturan notifikasi'),
                const SizedBox(height: 18),
                if (_c.loaded && !_c.permitted) _PermissionCard(_c),
                const _SectionLabel('Presensi'),
                _card([
                  _row(
                    key: const ValueKey('notif-row-checkin'),
                    icon: Icons.login_rounded,
                    title: 'Pengingat masuk',
                    subtitle: 'Sebelum batas $deadline',
                    value: s.checkIn,
                    divider: false,
                    onChanged: (v) => _c.update(s.copyWith(checkIn: v)),
                    extra: s.checkIn ? _leadPills(s) : null,
                  ),
                  _row(
                    key: const ValueKey('notif-row-missed'),
                    icon: Icons.schedule_rounded,
                    tone: (_redBg, _red),
                    title: 'Belum presensi masuk',
                    subtitle: 'Dikirim $missedAt kalau belum presensi',
                    value: s.missed,
                    onChanged: (v) => _c.update(s.copyWith(missed: v)),
                  ),
                  _row(
                    key: const ValueKey('notif-row-checkout'),
                    icon: Icons.logout_rounded,
                    title: 'Pengingat pulang',
                    subtitle:
                        'Jam ${_c.context.schedule.checkOutOpens}, kalau belum pulang',
                    value: s.checkOut,
                    onChanged: (v) => _c.update(s.copyWith(checkOut: v)),
                  ),
                ]),
                const SizedBox(height: 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'Tidak dikirim di akhir pekan, di luar periode magang, '
                    'dan pada hari kamu izin/sakit. Hari libur nasional belum '
                    'dikenali aplikasi.',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _soft,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

String _missedTime(String deadline) {
  final parts = deadline.split('.');
  final minutes = int.parse(parts[0]) * 60 + int.parse(parts[1]) + 1;
  return '${(minutes ~/ 60).toString().padLeft(2, '0')}.'
      '${(minutes % 60).toString().padLeft(2, '0')}';
}

/// Daftar notifikasi dari lonceng di Beranda: hari ini dan kemarin.
class NotificationInboxScreen extends StatefulWidget {
  const NotificationInboxScreen({super.key, required this.controller});

  final ReminderController controller;

  @override
  State<NotificationInboxScreen> createState() =>
      _NotificationInboxScreenState();
}

class _NotificationInboxScreenState extends State<NotificationInboxScreen> {
  ReminderController get _c => widget.controller;

  /// Batas "belum dibaca" saat layar dibuka; titik biru tetap tampil
  /// sampai layar ditutup.
  DateTime? _seenBefore;

  @override
  void initState() {
    super.initState();
    _seenBefore = _c.seenAt;
    _c.markSeen();
  }

  void _openSettings() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NotificationSettingsScreen(controller: _c),
    ),
  );

  @override
  Widget build(BuildContext context) => GlassBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _c,
          builder: (context, _) {
            final items = _c.inbox();
            final todayKey = _todayKey(_c.now());
            final todays = items.where((i) => i.day == todayKey).toList();
            final older = items.where((i) => i.day != todayKey).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
              children: [
                _Header(
                  'Notifikasi',
                  trailing: RoundIconButton(
                    key: const ValueKey('notif-open-settings'),
                    icon: Icons.settings_outlined,
                    tooltip: 'Pengaturan notifikasi',
                    onPressed: _openSettings,
                  ),
                ),
                const SizedBox(height: 18),
                if (_c.loaded && !_c.permitted) _PermissionCard(_c),
                if (items.isEmpty)
                  const GlassCard(
                    radius: 22,
                    padding: EdgeInsets.fromLTRB(18, 22, 18, 22),
                    child: Column(
                      children: [
                        _IconTile(Icons.notifications_none_rounded, size: 46),
                        SizedBox(height: 12),
                        Text(
                          'Belum ada notifikasi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Pengingat presensi hari ini dan kemarin muncul di sini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (todays.isNotEmpty) ...[
                  const _SectionLabel('Hari ini'),
                  for (final item in todays) _InboxCard(item, _unread(item)),
                ],
                if (older.isNotEmpty) ...[
                  const _SectionLabel('Kemarin'),
                  for (final item in older) _InboxCard(item, _unread(item)),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );

  bool _unread(AttendanceReminder item) =>
      _seenBefore == null || item.at.isAfter(_seenBefore!);
}

String _todayKey(DateTime now) {
  final w = now.toUtc().add(const Duration(hours: 7));
  return '${w.year.toString().padLeft(4, '0')}-'
      '${w.month.toString().padLeft(2, '0')}-'
      '${w.day.toString().padLeft(2, '0')}';
}

class _InboxCard extends StatelessWidget {
  const _InboxCard(this.item, this.unread);

  final AttendanceReminder item;
  final bool unread;

  (IconData, (Color, Color)?) get _look => switch (item.kind) {
    ReminderKind.checkIn => (Icons.login_rounded, null),
    ReminderKind.missed => (Icons.schedule_rounded, (_redBg, _red)),
    ReminderKind.checkOut => (Icons.logout_rounded, null),
    ReminderKind.recordedIn when item.late => (
      Icons.schedule_rounded,
      (_redBg, _red),
    ),
    ReminderKind.recordedIn || ReminderKind.recordedOut => (
      Icons.check_rounded,
      (AppColors.glassSuccessBg, AppColors.glassSuccess),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = _look;
    final showLate =
        item.late &&
        (item.kind == ReminderKind.recordedIn ||
            item.kind == ReminderKind.missed);
    return Padding(
      key: ValueKey('notif-item-${item.day}-${item.kind.name}'),
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        container: true,
        label: unread ? 'Belum dibaca' : null,
        child: GlassCard(
          radius: 22,
          color: const Color(0xD1FFFFFF),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _IconTile(icon, size: 38, tone: tone),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Presensi',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _soft,
                            ),
                          ),
                        ),
                        Text(
                          item.time,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _soft,
                          ),
                        ),
                        if (unread) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.accentEnd,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (showLate)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _redBg,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: _redBorder),
                            ),
                            child: const Text(
                              'Terlambat',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: _red,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.body,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lonceng di Beranda dengan titik biru bila ada notifikasi baru.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({
    super.key,
    required this.controller,
    required this.onPressed,
  });

  final ReminderController controller;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final unread = controller.unread;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          RoundIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: unread ? 'Notifikasi, ada yang baru' : 'Notifikasi',
            onPressed: onPressed,
          ),
          if (unread)
            Positioned(
              right: 9,
              top: 9,
              child: IgnorePointer(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _red,
                    border: Border.all(color: AppColors.white, width: 2),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Kartu pengingat di atas layar saat aplikasi sedang terbuka.
class ReminderBanner extends StatelessWidget {
  const ReminderBanner({
    super.key,
    required this.reminder,
    required this.onAction,
    required this.onDismiss,
  });

  final AttendanceReminder reminder;
  final VoidCallback onAction, onDismiss;

  @override
  Widget build(BuildContext context) {
    final card = _InboxCard(reminder, false);
    final (icon, tone) = card._look;
    final late = reminder.kind == ReminderKind.missed;
    final action = reminder.kind == ReminderKind.checkOut
        ? 'Presensi pulang'
        : 'Presensi sekarang';
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, -24 * (1 - t)),
              child: child,
            ),
          ),
          child: Dismissible(
            key: ValueKey('banner-${reminder.id}'),
            direction: DismissDirection.up,
            onDismissed: (_) => onDismiss(),
            child: Material(
              type: MaterialType.transparency,
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Container(
                  key: const ValueKey('reminder-banner'),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFAFFFFFF),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.white),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x38143278),
                        blurRadius: 22,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _IconTile(icon, size: 38, tone: tone),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'SI-MELAYUR · Presensi',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: _soft,
                                    ),
                                  ),
                                ),
                                Text(
                                  reminder.time,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _soft,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  reminder.title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (late)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _redBg,
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(color: _redBorder),
                                    ),
                                    child: const Text(
                                      'Terlambat',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: _red,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              reminder.body,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.muted,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                GradientPillButton(
                                  key: const ValueKey('banner-action'),
                                  label: action,
                                  height: 36,
                                  fontSize: 12.5,
                                  onPressed: onAction,
                                ),
                                SizedBox(
                                  height: 36,
                                  child: TextButton(
                                    key: const ValueKey('banner-later'),
                                    style: TextButton.styleFrom(
                                      backgroundColor: AppColors.glassTint,
                                      foregroundColor: AppColors.accentEnd,
                                      shape: const StadiumBorder(),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      textStyle: const TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    onPressed: onDismiss,
                                    child: const Text('Nanti'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
