import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Satu tugas harian buatan peserta. Disimpan hanya di HP.
class DailyTask {
  const DailyTask({
    required this.id,
    required this.title,
    this.time,
    this.done = false,
  });

  final String id;
  final String title;

  /// Jam opsional, bentuk `HH.mm` (WIB).
  final String? time;
  final bool done;

  DailyTask copyWith({bool? done}) =>
      DailyTask(id: id, title: title, time: time, done: done ?? this.done);

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    if (time != null) 'time': time,
    'done': done,
  };

  static DailyTask? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'], title = json['title'], time = json['time'];
    if (id is! String || title is! String || title.trim().isEmpty) {
      return null;
    }
    return DailyTask(
      id: id,
      title: title,
      time: time is String && validTaskTime(time) ? time : null,
      done: json['done'] == true,
    );
  }
}

/// `true` bila [value] berbentuk `HH.mm` yang sah.
bool validTaskTime(String value) =>
    RegExp(r'^([01]\d|2[0-3])\.[0-5]\d$').hasMatch(value);

/// Tempat simpan tugas; diganti memori saat tes.
abstract class TaskStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SharedPreferencesTaskStore implements TaskStore {
  const SharedPreferencesTaskStore();

  @override
  Future<String?> read(String key) async {
    try {
      return (await SharedPreferences.getInstance()).getString(key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await (await SharedPreferences.getInstance()).setString(key, value);
    } catch (_) {
      // Penyimpanan tidak tersedia (mis. tes); tugas tetap ada di memori.
    }
  }
}

class MemoryTaskStore implements TaskStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

/// Kunci penyimpanan per akun per tanggal (`yyyy-MM-dd`).
String taskKey(String account, String day) =>
    'tasks.v1.${account.trim().toLowerCase()}.$day';

/// Urutan tampilan: yang berjam lebih dulu menurut jam, lalu tanpa jam.
List<DailyTask> sortTasks(Iterable<DailyTask> tasks) {
  final list = tasks.toList();
  int rank(DailyTask t) => t.time == null ? 1 : 0;
  list.sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    if (r != 0) return r;
    return (a.time ?? '').compareTo(b.time ?? '');
  });
  return list;
}

/// Daftar tugas satu akun untuk satu hari.
class DailyTaskList {
  DailyTaskList(this.store, {required this.account, required this.day});

  final TaskStore store;
  final String account;
  final String day;
  List<DailyTask> _tasks = const [];
  int _seq = 0;

  List<DailyTask> get tasks => List.unmodifiable(_tasks);
  List<DailyTask> get open => sortTasks(_tasks.where((t) => !t.done));
  List<DailyTask> get done => _tasks.where((t) => t.done).toList();

  Future<void> load() async {
    final raw = await store.read(taskKey(account, day));
    if (raw == null) {
      _tasks = const [];
      return;
    }
    try {
      final list = jsonDecode(raw);
      _tasks = list is List
          ? list.map(DailyTask.fromJson).whereType<DailyTask>().toList()
          : const [];
    } on FormatException {
      _tasks = const [];
    }
  }

  Future<void> _save() =>
      store.write(taskKey(account, day), jsonEncode(_tasks));

  Future<DailyTask?> add(String title, {String? time}) async {
    final name = title.trim();
    if (name.isEmpty) return null;
    final task = DailyTask(
      id: '${DateTime.now().microsecondsSinceEpoch}-${_seq++}',
      title: name.length > 80 ? name.substring(0, 80) : name,
      time: time != null && validTaskTime(time) ? time : null,
    );
    _tasks = [..._tasks, task];
    await _save();
    return task;
  }

  Future<void> setDone(String id, bool done) async {
    _tasks = [for (final t in _tasks) t.id == id ? t.copyWith(done: done) : t];
    await _save();
  }

  /// Menghapus tugas dan mengembalikannya (untuk tombol Batalkan).
  Future<(int, DailyTask)?> remove(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index < 0) return null;
    final task = _tasks[index];
    _tasks = [..._tasks]..removeAt(index);
    await _save();
    return (index, task);
  }

  Future<void> restore(int index, DailyTask task) async {
    final list = [..._tasks];
    list.insert(index.clamp(0, list.length), task);
    _tasks = list;
    await _save();
  }
}

/// `true` bila jam masuk [checkIn] (`HH.mm`) melewati [deadline] (`HH:mm`
/// atau `HH.mm`). Sama dengan server: 07:30 tepat waktu, 07:31 terlambat.
bool isLateCheckIn(String? checkIn, String deadline) {
  if (checkIn == null) return false;
  final a = checkIn.replaceAll(':', '.');
  final b = deadline.replaceAll(':', '.');
  if (!validTaskTime(a) || !validTaskTime(b)) return false;
  return a.compareTo(b) > 0;
}
