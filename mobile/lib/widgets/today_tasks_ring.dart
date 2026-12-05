import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../services/daily_tasks.dart';
import '../theme/app_theme.dart';

const _green = Color(0xFF11875A);
const _greenBg = Color(0xFFDDF4EA);
const _late = Color(0xFFC2452F);

/// Varian "Beranda v3": cincin progres, kolom tambah tugas, daftar centang,
/// dan cincin kartu "Sudah selesai" yang bisa digeser.
class TodayTasksRing extends StatefulWidget {
  const TodayTasksRing({
    super.key,
    required this.store,
    required this.account,
    required this.day,
    this.checkIn,
    this.checkOut,
    this.late = false,
  });

  final TaskStore store;
  final String account;
  final String day;
  final String? checkIn, checkOut;
  final bool late;

  @override
  State<TodayTasksRing> createState() => _TodayTasksRingState();
}

class _Item {
  const _Item(this.title, this.meta, {this.task, this.auto = false});
  final String title, meta;
  final DailyTask? task;
  final bool auto;
  bool get lateMeta => meta.contains('Terlambat');
}

class _TodayTasksRingState extends State<TodayTasksRing> {
  late DailyTaskList _list;
  bool _loaded = false;
  final _input = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _open();
    _input.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(TodayTasksRing old) {
    super.didUpdateWidget(old);
    if (old.account != widget.account ||
        old.day != widget.day ||
        old.store != widget.store) {
      _open();
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _open() {
    final list = DailyTaskList(
      widget.store,
      account: widget.account,
      day: widget.day,
    );
    _list = list;
    _loaded = false;
    list.load().then((_) {
      if (mounted && identical(list, _list)) setState(() => _loaded = true);
    });
  }

  List<_Item> get _todo => [
    if (_loaded)
      for (final t in _list.open) _Item(t.title, t.time ?? 'Hari ini', task: t),
    if (widget.checkIn == null)
      const _Item('Presensi masuk', 'Otomatis dari presensi', auto: true),
    if (widget.checkOut == null)
      const _Item('Presensi pulang', 'Otomatis dari presensi', auto: true),
  ];

  List<_Item> get _done => [
    if (widget.checkIn != null)
      _Item(
        'Presensi masuk',
        widget.late
            ? 'Jam ${widget.checkIn} · Terlambat'
            : 'Jam ${widget.checkIn}',
        auto: true,
      ),
    if (widget.checkOut != null)
      _Item('Presensi pulang', 'Jam ${widget.checkOut}', auto: true),
    if (_loaded)
      for (final t in _list.done)
        _Item(t.title, t.time == null ? 'Pribadi' : '${t.time}', task: t),
  ];

  void _snack(String text, VoidCallback undo) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(label: 'Batalkan', onPressed: undo),
        ),
      );
  }

  Future<void> _add() async {
    final title = _input.text.trim();
    if (title.isEmpty || !_loaded) return;
    await _list.add(title);
    _input.clear();
    if (mounted) setState(() {});
  }

  Future<void> _setDone(DailyTask task, bool done) async {
    await _list.setDone(task.id, done);
    if (!mounted) return;
    setState(() {});
    _snack(
      done ? '"${task.title}" selesai' : '"${task.title}" dibuka lagi',
      () async {
        await _list.setDone(task.id, !done);
        if (mounted) setState(() {});
      },
    );
  }

  Future<void> _delete(DailyTask task) async {
    final removed = await _list.remove(task.id);
    if (!mounted || removed == null) return;
    setState(() {});
    _snack('"${task.title}" dihapus', () async {
      await _list.restore(removed.$1, removed.$2);
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final todo = _todo, done = _done;
    final total = todo.length + done.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xCCFFFFFF),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14284682),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _ProgressRing(done: done.length, total: total),
              const SizedBox(width: 14),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tugas hari ini',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.3,
                        ),
                      ),
                      Text(
                        todo.isEmpty
                            ? 'Semua beres, mantap!'
                            : '${todo.length} tugas lagi · semangat!',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 14, right: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F6FC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD3DEF0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    maxLength: 80,
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.sentences,
                    onSubmitted: (_) => _add(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Tulis tugas baru…',
                      semanticCounterText: '',
                      counterText: '',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'Tambah tugas',
                  excludeSemantics: true,
                  child: Material(
                    color: _input.text.trim().isEmpty
                        ? const Color(0xFFA9BEE6)
                        : AppColors.accentEnd,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _input.text.trim().isEmpty ? null : _add,
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.add_rounded,
                          color: AppColors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < todo.length; i++)
            _TodoRow(
              key: ValueKey(todo[i].task?.id ?? 'auto-${todo[i].title}'),
              item: todo[i],
              divider: i > 0,
              onDone: todo[i].task == null
                  ? null
                  : () => _setDone(todo[i].task!, true),
              onDelete: todo[i].task == null
                  ? null
                  : () => _delete(todo[i].task!),
            ),
          if (done.isNotEmpty) ...[
            const SizedBox(height: 14),
            _DoneRing(items: done, onReopen: (task) => _setDone(task, false)),
          ],
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.done, required this.total});

  final int done, total;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$done dari $total tugas selesai',
    excludeSemantics: true,
    child: SizedBox(
      width: 60,
      height: 60,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: total == 0 ? 0 : done / total),
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => CustomPaint(
          painter: _RingPainter(value),
          child: Center(
            child: Text(
              '$done/$total',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect.deflate(4),
      0,
      math.pi * 2,
      false,
      paint..color = AppColors.glassIconBg,
    );
    if (value > 0) {
      canvas.drawArc(
        rect.deflate(4),
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint..color = AppColors.accentEnd,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}

class _TodoRow extends StatelessWidget {
  const _TodoRow({
    super.key,
    required this.item,
    required this.divider,
    this.onDone,
    this.onDelete,
  });

  final _Item item;
  final bool divider;
  final VoidCallback? onDone, onDelete;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 54),
      decoration: BoxDecoration(
        border: divider
            ? const Border(top: BorderSide(color: AppColors.glassDivider))
            : null,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onDone,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 44,
              height: 48,
              child: Center(
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: onDone == null
                          ? const Color(0xFFD3DEF0)
                          : const Color(0xFFA9BEE6),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  item.meta,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: item.auto
                  ? AppColors.glassIconBg
                  : const Color(0xFFEFE8FB),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              item.auto ? 'OTOMATIS' : 'PRIBADI',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: .3,
                color: item.auto
                    ? AppColors.accentEnd
                    : const Color(0xFF6B45B8),
              ),
            ),
          ),
        ],
      ),
    );
    final semantic = Semantics(
      container: true,
      checked: false,
      label: '${item.title}, ${item.meta}',
      hint: onDone == null ? 'Tercentang otomatis saat presensi' : null,
      onTap: onDone,
      customSemanticsActions: onDelete == null
          ? null
          : {const CustomSemanticsAction(label: 'Hapus tugas'): onDelete!},
      excludeSemantics: true,
      child: row,
    );
    if (onDelete == null) return semantic;
    return Dismissible(
      key: ValueKey('del-${key.toString()}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: AppColors.logout,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          'Hapus',
          style: TextStyle(color: AppColors.white, fontWeight: FontWeight.w800),
        ),
      ),
      onDismissed: (_) => onDelete!(),
      child: semantic,
    );
  }
}

/// Kartu tugas selesai yang tersusun melengkung seperti cincin. Geser ke
/// kiri/kanan atau pakai panah untuk memutar.
class _DoneRing extends StatefulWidget {
  const _DoneRing({required this.items, required this.onReopen});

  final List<_Item> items;
  final ValueChanged<DailyTask> onReopen;

  @override
  State<_DoneRing> createState() => _DoneRingState();
}

class _DoneRingState extends State<_DoneRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController.unbounded(
    vsync: this,
  );
  double _dragStart = 0;

  int get _count => widget.items.length;
  int get _index => _spin.value.round().clamp(0, _count - 1);

  @override
  void initState() {
    super.initState();
    _spin.value = 0;
  }

  @override
  void didUpdateWidget(_DoneRing old) {
    super.didUpdateWidget(old);
    if (_spin.value > _count - 1) _spin.value = (_count - 1).toDouble();
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  void _goTo(double target) {
    final to = target.roundToDouble().clamp(0, _count - 1).toDouble();
    // Dorongan cepat lalu meluncur pelan.
    _spin.animateTo(
      to,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutQuart,
    );
  }

  Widget _arrow(IconData icon, String label, VoidCallback? onTap) => IconButton(
    tooltip: label,
    onPressed: onTap,
    style: IconButton.styleFrom(
      backgroundColor: AppColors.white,
      side: const BorderSide(color: Color(0xFFD3DEF0)),
      minimumSize: const Size(40, 40),
    ),
    icon: Icon(icon, size: 18, color: AppColors.ink),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sudah selesai · $_count',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _green,
                    ),
                  ),
                  const Text(
                    'Geser cincin untuk melihat semua',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedBuilder(
              animation: _spin,
              builder: (context, _) => Row(
                children: [
                  _arrow(
                    Icons.chevron_left_rounded,
                    'Tugas selesai sebelumnya',
                    _index > 0 ? () => _goTo(_index - 1.0) : null,
                  ),
                  const SizedBox(width: 6),
                  _arrow(
                    Icons.chevron_right_rounded,
                    'Tugas selesai berikutnya',
                    _index < _count - 1 ? () => _goTo(_index + 1.0) : null,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const cardW = 116.0, cardH = 116.0;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) {
                _spin.stop();
                _dragStart = _spin.value;
              },
              onHorizontalDragUpdate: (d) {
                _spin.value = (_spin.value - d.delta.dx / 90).clamp(
                  -.4,
                  _count - .6,
                );
              },
              onHorizontalDragEnd: (d) {
                final fling = -(d.primaryVelocity ?? 0) / 900;
                final target = _spin.value + fling.clamp(-2.0, 2.0);
                _goTo((target - _dragStart).abs() < .15 ? _dragStart : target);
              },
              // Semua kartu dan garis dipotong di dalam kotak, juga saat digeser.
              child: ClipRect(
                key: const ValueKey('done-ring-clip'),
                child: SizedBox(
                  height: 160,
                  child: AnimatedBuilder(
                    animation: _spin,
                    builder: (context, _) {
                      final pos = _spin.value;
                      final order = List.generate(_count, (i) => i)
                        ..sort(
                          (a, b) => (b - pos).abs().compareTo((a - pos).abs()),
                        );
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: CustomPaint(painter: _ArcPainter()),
                          ),
                          for (final i in order)
                            if ((i - pos).abs() < 2.6)
                              _placed(i, i - pos, width, cardW, cardH),
                        ],
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        AnimatedBuilder(
          animation: _spin,
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < _count; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _index ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _index
                        ? AppColors.accentEnd
                        : const Color(0xFFC9D4E6),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _placed(int i, double offset, double width, double w, double h) {
    final item = widget.items[i];
    final a = offset.abs();
    final center = a < .5;
    final x = width / 2 - w / 2 + offset * (width * .3);
    final y = 6 + a * a * 18;
    final scale = 1 - math.min(a, 2.4) * .11;
    final opacity = (1 - math.max(0, a - .6) * .45).clamp(0.0, 1.0);
    final card = Container(
      width: w,
      height: h,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: center
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.cardStart,
                  AppColors.cardMidLight,
                  AppColors.accentEnd,
                ],
              )
            : null,
        color: center ? null : AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: center ? AppColors.white : const Color(0xFFDCE6F6),
        ),
        boxShadow: [
          BoxShadow(
            color: center ? const Color(0x471E46AA) : const Color(0x1A284682),
            blurRadius: center ? 24 : 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: center ? const Color(0x40FFFFFF) : _greenBg,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              size: 16,
              color: center ? AppColors.white : _green,
            ),
          ),
          const Spacer(),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: center ? AppColors.white : AppColors.ink,
            ),
          ),
          Text(
            item.meta,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: center
                  ? (item.lateMeta
                        ? const Color(0xFFFFD9D2)
                        : AppColors.onCardMuted)
                  : (item.lateMeta ? _late : AppColors.muted),
            ),
          ),
        ],
      ),
    );
    final task = item.task;
    return Positioned(
      left: x,
      top: y,
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: offset * .2,
          child: Transform.scale(
            scale: scale,
            child: Semantics(
              container: true,
              label: '${item.title}, selesai, ${item.meta}',
              customSemanticsActions: task == null
                  ? null
                  : {
                      const CustomSemanticsAction(
                        label: 'Batalkan selesai',
                      ): () =>
                          widget.onReopen(task),
                    },
              excludeSemantics: true,
              child: GestureDetector(
                onTap: center
                    ? (task == null ? null : () => _confirmReopen(task))
                    : () => _goTo(i.toDouble()),
                child: card,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReopen(DailyTask task) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buka lagi tugas ini?'),
        content: Text('"${task.title}" akan kembali ke daftar tugas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tidak'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buka lagi'),
          ),
        ],
      ),
    );
    if (yes == true) widget.onReopen(task);
  }
}

class _ArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC9D8F2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..moveTo(0, size.height * .92)
      ..quadraticBezierTo(
        size.width / 2,
        size.height * .1,
        size.width,
        size.height * .92,
      );
    // Garis putus-putus.
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
        d += 9;
      }
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => false;
}
