import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'attendance_reminders.dart';
import 'daily_tasks.dart';

/// Penjadwal notifikasi di HP. Diganti versi palsu saat tes.
abstract class ReminderScheduler {
  /// [onOpen] dipanggil saat notifikasi diketuk ketika aplikasi berjalan.
  Future<void> init(VoidCallback onOpen);

  /// Notifikasi bisa dipakai di perangkat ini (setelah [init]).
  bool get available;

  /// Izin notifikasi dari sistem sudah diberikan.
  Future<bool> permitted();

  /// Minta izin notifikasi (Android 13+). Hasil: diizinkan atau tidak.
  Future<bool> requestPermission();

  /// Ganti seluruh jadwal pengingat dengan [reminders].
  Future<void> replaceAll(List<AttendanceReminder> reminders);

  /// Batalkan satu pengingat (yang dijadwalkan atau sudah tampil).
  Future<void> cancel(int id);
}

/// Pengingat lokal lewat flutter_local_notifications. Semua galat plugin
/// ditelan: pengingat adalah fitur bantu dan tidak boleh mengganggu presensi.
class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const channelId = 'pengingat_presensi';
  static const _channelName = 'Pengingat presensi';

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _ready;
  tz.Location? _jakarta;
  bool _available = false;

  @override
  bool get available => _available;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> init(VoidCallback onOpen) async {
    _ready ??= _init(onOpen);
    await _ready;
  }

  Future<bool> _init(VoidCallback onOpen) async {
    try {
      tz_data.initializeTimeZones();
      _jakarta = tz.getLocation('Asia/Jakarta');
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_notify'),
        ),
        onDidReceiveNotificationResponse: (_) => onOpen(),
      );
      // Hanya Android yang disiapkan; platform lain (dan tes) tanpa pengingat.
      _available = _android != null;
      return _available;
    } catch (error) {
      debugPrint('Notifikasi tidak tersedia: $error');
      return false;
    }
  }

  @override
  Future<bool> permitted() async {
    try {
      return await _android?.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> replaceAll(List<AttendanceReminder> reminders) async {
    if (await (_ready ?? Future.value(false)) != true) return;
    final location = _jakarta;
    if (location == null) return;
    try {
      await _plugin.cancelAllPendingNotifications();
      // Alarm tepat waktu hanya bila HP mengizinkan (Android 14+ perlu izin
      // khusus); selain itu Android boleh menggeser beberapa menit.
      final exact = await _android?.canScheduleExactNotifications() ?? false;
      for (final reminder in reminders) {
        await _plugin.zonedSchedule(
          id: reminder.id,
          scheduledDate: tz.TZDateTime.from(reminder.at, location),
          title: reminder.title,
          body: reminder.body,
          payload: 'beranda',
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              _channelName,
              channelDescription:
                  'Pengingat presensi masuk dan pulang di hari kerja.',
              importance: Importance.high,
              priority: Priority.high,
              category: AndroidNotificationCategory.reminder,
              color: Color(0xFF2456C7),
            ),
          ),
        );
      }
    } catch (error) {
      debugPrint('Jadwal pengingat gagal: $error');
    }
  }

  @override
  Future<void> cancel(int id) async {
    if (await (_ready ?? Future.value(false)) != true) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }
}

/// Pengaturan dan jadwal pengingat milik peserta yang sedang masuk.
class ReminderController extends ChangeNotifier {
  ReminderController({
    ReminderScheduler? scheduler,
    TaskStore? store,
    DateTime Function()? clock,
  }) : scheduler = scheduler ?? LocalReminderScheduler(),
       store = store ?? const SharedPreferencesTaskStore(),
       _clock = clock ?? DateTime.now;

  final ReminderScheduler scheduler;
  final TaskStore store;
  final DateTime Function() _clock;

  ReminderSettings _settings = const ReminderSettings();
  ReminderContext? _context;
  bool _loaded = false;
  bool _permitted = false;
  Future<void>? _loading;

  /// Bertambah setiap kali notifikasi diketuk; Beranda pindah ke tab utama.
  final opened = ValueNotifier<int>(0);

  ReminderSettings get settings => _settings;
  bool get loaded => _loaded;

  /// Fitur pengingat tersedia di perangkat ini.
  bool get available => _loaded && scheduler.available;

  /// Izin notifikasi sistem, menurut pemeriksaan terakhir.
  bool get permitted => _permitted;
  DateTime now() => _clock();
  ReminderContext get context => _context ?? const ReminderContext();

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    await scheduler.init(() => opened.value++);
    _settings = ReminderSettings.decode(
      await store.read(ReminderSettings.storageKey),
    );
    _permitted = await scheduler.permitted();
    _seenAt = DateTime.tryParse(await store.read(_seenKey) ?? '');
    _loaded = true;
    notifyListeners();
  }

  /// Simpan pengaturan baru lalu jadwalkan ulang.
  Future<void> update(ReminderSettings next) async {
    _settings = next;
    notifyListeners();
    await store.write(ReminderSettings.storageKey, next.encode());
    await _reschedule();
  }

  /// Jawaban lembar ajakan: aktifkan (minta izin sistem) atau nanti saja.
  Future<void> answerInvite({required bool enable}) async {
    if (enable) await requestPermission();
    await update(_settings.copyWith(asked: true));
  }

  Future<bool> requestPermission() async {
    _permitted =
        await scheduler.requestPermission() || await scheduler.permitted();
    notifyListeners();
    await _reschedule();
    return _permitted;
  }

  Future<void> refreshPermission() async {
    final value = await scheduler.permitted();
    if (value == _permitted) return;
    _permitted = value;
    notifyListeners();
    await _reschedule();
  }

  /// Data presensi terbaru: dipanggil setelah login, muat ulang, dan presensi.
  Future<void> sync(ReminderContext context) async {
    _context = context;
    notifyListeners();
    await load();
    await _reschedule();
  }

  /// Keluar akun: hapus semua jadwal.
  Future<void> clear() async {
    _context = null;
    _disarm();
    banner.value = null;
    await scheduler.replaceAll(const []);
  }

  Future<void> _reschedule() async {
    final context = _context;
    if (!_loaded || context == null) return;
    _dropStaleBanner(context);
    await scheduler.replaceAll(
      _permitted
          ? planReminders(now: _clock(), settings: _settings, context: context)
          : const [],
    );
    if (_foreground) _arm();
  }

  // ------------------------------------------------------------------
  // Kartu pengingat di dalam aplikasi (aplikasi sedang terbuka)
  // ------------------------------------------------------------------

  /// Pengingat yang sedang tampil sebagai kartu di atas layar aplikasi.
  final banner = ValueNotifier<AttendanceReminder?>(null);

  bool _foreground = false;
  final _timers = <Timer>[];
  final _shown = <int>{};

  /// Aplikasi terbuka di layar: pengingat tampil sebagai kartu di dalam
  /// aplikasi, notifikasi Android untuk jam itu dibatalkan sesaat sebelumnya.
  /// Saat aplikasi ditutup, jadwal Android dipulihkan.
  void setForeground(bool value) {
    if (_foreground == value) return;
    _foreground = value;
    if (value) {
      _arm();
    } else {
      _disarm();
      unawaited(_reschedule());
    }
  }

  void _disarm() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
  }

  void _arm() {
    _disarm();
    final context = _context;
    if (!_foreground || !_loaded || context == null) return;
    final now = _clock();
    final next = planReminders(
      now: now,
      settings: _settings,
      context: context,
      days: 2,
    ).where((r) => !_shown.contains(r.id)).firstOrNull;
    if (next == null) return;
    final wait = next.at.difference(now);
    final early = wait - const Duration(seconds: 3);
    _timers
      ..add(
        Timer(early.isNegative ? Duration.zero : early, () {
          unawaited(scheduler.cancel(next.id));
        }),
      )
      ..add(
        Timer(wait, () {
          _shown.add(next.id);
          banner.value = next;
          _arm();
        }),
      );
  }

  void dismissBanner() => banner.value = null;

  /// Kartu "belum presensi" hilang sendiri setelah presensinya tercatat.
  void _dropStaleBanner(ReminderContext context) {
    final shown = banner.value;
    if (shown == null) return;
    final record = context.recordOn(shown.day);
    final done = switch (shown.kind) {
      ReminderKind.checkOut => record['checkOut'] != null,
      _ => record['checkIn'] != null,
    };
    if (done) banner.value = null;
  }

  /// Item daftar notifikasi untuk hari ini dan kemarin.
  List<AttendanceReminder> inbox() => _context == null
      ? const []
      : inboxItems(now: _clock(), settings: _settings, context: _context!);

  static const _seenKey = 'notif.seen.v1';
  DateTime? _seenAt;

  /// Waktu terakhir daftar notifikasi dibuka.
  DateTime? get seenAt => _seenAt;

  /// Item ini muncul setelah kunjungan terakhir ke daftar notifikasi.
  bool isUnread(AttendanceReminder item) =>
      _seenAt == null || item.at.isAfter(_seenAt!);

  /// Ada item yang lebih baru dari kunjungan terakhir ke daftar notifikasi.
  bool get unread {
    final latest = inbox().firstOrNull;
    return latest != null && isUnread(latest);
  }

  Future<void> markSeen() async {
    _seenAt = _clock().toUtc();
    await store.write(_seenKey, _seenAt!.toIso8601String());
    notifyListeners();
  }

  @override
  void dispose() {
    _disarm();
    banner.dispose();
    opened.dispose();
    super.dispose();
  }
}
