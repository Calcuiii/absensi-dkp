import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/leave.dart';
import '../../services/laravel_gateway.dart' show ServiceFailure;
import '../../theme/app_theme.dart';
import '../../widgets/glass_widgets.dart';
import '../../widgets/leave_widgets.dart';
import '../../widgets/samudra_widgets.dart' show monthShort;

/// Berkas bukti yang dipilih peserta (foto surat dokter, dsb.).
class PickedProof {
  const PickedProof({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}

typedef ProofPicker = Future<PickedProof?> Function(ImageSource source);

Future<PickedProof?> _pickWithCamera(ImageSource source) async {
  final image = await ImagePicker().pickImage(
    source: source,
    imageQuality: 80,
    maxWidth: 1600,
  );
  if (image == null) return null;
  return PickedProof(bytes: await image.readAsBytes(), name: image.name);
}

/// Hasil layar izin/sakit: ke tab mana Beranda dibuka setelahnya.
enum LeaveExit { history, home }

const _weekdays = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _maxBytes = 5 * 1024 * 1024;

String leaveDateLabel(DateTime start, DateTime end) => start == end
    ? '${_weekdays[start.weekday - 1]}, ${start.day} ${monthShort(start.month)}'
    : leaveRange(start, end, monthShort);

/// Formulir izin/sakit lalu layar "Pengajuan terkirim!". Tidak ada
/// persetujuan dan tidak ada langkah WhatsApp: pengajuan langsung tercatat.
class LeaveFormScreen extends StatefulWidget {
  const LeaveFormScreen({
    super.key,
    required this.today,
    required this.onSubmit,
    this.firstName = '',
    this.pickProof = _pickWithCamera,
  });

  /// Tanggal hari ini (WIB), tanpa jam.
  final DateTime today;
  final Future<LeaveRequest> Function(LeaveDraft draft) onSubmit;
  final String firstName;
  final ProofPicker pickProof;

  @override
  State<LeaveFormScreen> createState() => _LeaveFormScreenState();
}

enum _When { today, tomorrow, custom }

class _LeaveFormScreenState extends State<LeaveFormScreen> {
  static const _reasons = {
    LeaveType.sick: [
      'Demam',
      'Periksa ke dokter',
      'Flu & batuk',
      'Sakit perut',
    ],
    LeaveType.permit: ['Urusan keluarga', 'Urusan kampus', 'Keperluan pribadi'],
  };

  final _note = TextEditingController();
  LeaveType _type = LeaveType.sick;
  _When _when = _When.today;
  DateTimeRange? _custom;
  String? _reason;
  PickedProof? _proof;
  bool _sending = false;
  String? _error;
  LeaveRequest? _sent;

  DateTime get _today => DateUtils.dateOnly(widget.today);

  (DateTime, DateTime) get _range => switch (_when) {
    _When.today => (_today, _today),
    _When.tomorrow => (
      _today.add(const Duration(days: 1)),
      _today.add(const Duration(days: 1)),
    ),
    _When.custom => (_custom!.start, _custom!.end),
  };

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _setType(LeaveType type) => setState(() {
    if (_type != type) _reason = null;
    _type = type;
    _error = null;
  });

  Future<void> _pickDates() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: _today.subtract(const Duration(days: 7)),
      lastDate: DateUtils.addDaysToDate(_today, leaveAdvanceDays),
      initialDateRange: _custom,
      helpText: 'Pilih tanggal izin/sakit',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      saveText: 'Pilih',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _custom = DateTimeRange(
        start: DateUtils.dateOnly(picked.start),
        end: DateUtils.dateOnly(picked.end),
      );
      _when = _When.custom;
      _error = null;
    });
  }

  Future<void> _addProof() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final proof = await widget.pickProof(source);
      if (proof == null || !mounted) return;
      setState(() {
        if (proof.bytes.length > _maxBytes) {
          _error = 'Foto terlalu besar. Maksimal 5 MB.';
        } else {
          _proof = proof;
          _error = null;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Foto belum dapat diambil. Coba kembali.');
      }
    }
  }

  Future<void> _submit() async {
    if (_sending) return;
    final note = _note.text.trim();
    final reason = _reason ?? '';
    String? problem;
    if (reason.isEmpty && note.isEmpty) {
      problem = 'Pilih keterangan atau tulis alasan singkat.';
    } else if (_type == LeaveType.sick && _proof == null) {
      problem = 'Sakit perlu bukti. Tambahkan foto surat dokter atau resep.';
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final (start, end) = _range;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final sent = await widget.onSubmit(
        LeaveDraft(
          type: _type,
          startDate: start,
          endDate: end,
          reason: reason,
          note: note,
          attachment: _proof?.bytes,
          attachmentName: _proof?.name,
        ),
      );
      if (mounted) setState(() => _sent = sent);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is ServiceFailure
              ? error.message
              : 'Pengajuan belum terkirim. Coba kembali.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sent = _sent;
    return PopScope(
      canPop: !_sending,
      child: GlassBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: sent == null
                ? _form()
                : _SentView(leave: sent, name: widget.firstName),
          ),
        ),
      ),
    );
  }

  Widget _form() {
    final (start, end) = _range;
    final tomorrow = _today.add(const Duration(days: 1));
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
            children: [
              Row(
                children: [
                  RoundIconButton(
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Kembali',
                    iconSize: 24,
                    background: AppColors.white,
                    onPressed: _sending ? null : () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      'Izin / Sakit',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
              const SizedBox(height: 14),
              Semantics(
                header: true,
                child: const Text(
                  'Kenapa tidak bisa hadir?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.7,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pilih salah satu, lalu lengkapi sedikit info',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final type in LeaveType.values) ...[
                    if (type != LeaveType.values.first)
                      const SizedBox(width: 12),
                    Expanded(
                      child: _TypeBox(
                        type: type,
                        selected: _type == type,
                        onTap: () => _setType(type),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              const _Label('Kapan?'),
              const SizedBox(height: 8),
              _PillRow(
                children: [
                  _ChoicePill(
                    label:
                        'Hari ini · ${_today.day} ${monthShort(_today.month)}',
                    selected: _when == _When.today,
                    onTap: () => setState(() => _when = _When.today),
                  ),
                  _ChoicePill(
                    label:
                        'Besok · ${tomorrow.day} ${monthShort(tomorrow.month)}',
                    selected: _when == _When.tomorrow,
                    onTap: () => setState(() => _when = _When.tomorrow),
                  ),
                  _ChoicePill(
                    label: _when == _When.custom
                        ? leaveRange(start, end, monthShort)
                        : 'Pilih tanggal',
                    icon: Icons.calendar_month_rounded,
                    selected: _when == _When.custom,
                    onTap: _pickDates,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const _Label('Keterangan'),
              const SizedBox(height: 8),
              _PillRow(
                children: [
                  for (final reason in _reasons[_type]!)
                    _ChoicePill(
                      label: reason,
                      selected: _reason == reason,
                      onTap: () => setState(() {
                        _reason = _reason == reason ? null : reason;
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                key: const ValueKey('leave-note'),
                controller: _note,
                maxLength: 500,
                minLines: 2,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
                decoration: InputDecoration(
                  hintText: _type == LeaveType.sick
                      ? 'Ceritakan singkat, mis. istirahat di rumah'
                      : 'Ceritakan singkat keperluanmu',
                  counterText: '',
                  filled: true,
                  fillColor: AppColors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.glassDivider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.glassDivider),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.accentEnd,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _Label(
                _type == LeaveType.sick
                    ? 'Bukti (wajib untuk sakit)'
                    : 'Bukti (opsional)',
              ),
              const SizedBox(height: 8),
              _proofRow(),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 6, 22, 0),
            child: Semantics(
              liveRegion: true,
              child: GlassMessage(text: _error!, error: true),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
          child: SizedBox(
            width: double.infinity,
            child: GradientPillButton(
              key: const ValueKey('leave-submit'),
              label: _sending ? 'Mengirim…' : 'Kirim pengajuan',
              busy: _sending,
              onPressed: _submit,
            ),
          ),
        ),
      ],
    );
  }

  Widget _proofRow() {
    final proof = _proof;
    return SizedBox(
      height: 84,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 13,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.glassDivider),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 46,
                      height: 58,
                      child: proof == null
                          ? const ColoredBox(
                              color: AppColors.glassTint,
                              child: Icon(
                                Icons.description_outlined,
                                color: AppColors.glassChevron,
                              ),
                            )
                          : Image.memory(
                              proof.bytes,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const ColoredBox(
                                color: AppColors.glassTint,
                                child: Icon(Icons.image_outlined),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          proof?.name ?? 'Belum ada foto',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          proof != null
                              ? 'Siap dikirim'
                              : _type == LeaveType.sick
                              ? 'Surat dokter / resep'
                              : 'Boleh dikosongkan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: proof != null
                                ? AppColors.glassSuccess
                                : AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (proof != null)
                    IconButton(
                      tooltip: 'Hapus foto',
                      visualDensity: VisualDensity.compact,
                      onPressed: _sending
                          ? null
                          : () => setState(() => _proof = null),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 10,
            child: _DashedBox(
              onTap: _sending ? null : _addProof,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.photo_camera_outlined,
                    color: AppColors.accentEnd,
                    size: 22,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    proof == null ? 'Tambah foto' : 'Ganti foto',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accentEnd,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w800,
      color: AppColors.muted,
    ),
  );
}

/// Baris pil yang bisa digeser ke samping, menempel ke tepi kanan layar.
class _PillRow extends StatelessWidget {
  const _PillRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    clipBehavior: Clip.none,
    child: Row(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          child,
        ],
      ],
    ),
  );
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Container(
      height: 38,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        gradient: selected ? AppGradients.accent : null,
        color: selected ? null : AppColors.white,
        border: selected ? null : Border.all(color: AppColors.glassDivider),
        boxShadow: selected ? AppGradients.accentShadow : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? AppColors.white : AppColors.accentEnd,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected ? AppColors.white : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _TypeBox extends StatelessWidget {
  const _TypeBox({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final LeaveType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sick = type == LeaveType.sick;
    return Semantics(
      button: true,
      selected: selected,
      label: '${type.label}, ${sick ? 'perlu bukti surat' : 'keperluan lain'}',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 132,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: selected ? AppColors.accentEnd : AppColors.glassDivider,
            width: selected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? const Color(0x2E2456C7)
                  : const Color(0x0F284682),
              blurRadius: selected ? 28 : 16,
              offset: Offset(0, selected ? 14 : 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(26),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                if (selected)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accentEnd,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected ? null : AppColors.glassTint,
                          gradient: selected
                              ? const RadialGradient(
                                  center: Alignment(-.3, -.4),
                                  colors: [
                                    AppColors.white,
                                    Color(0xFFDCE8FF),
                                    Color(0xFFB9D0FB),
                                  ],
                                  stops: [0, .6, 1],
                                )
                              : null,
                        ),
                        child: Icon(
                          sick
                              ? Icons.thermostat_rounded
                              : Icons.description_outlined,
                          size: 30,
                          color: selected
                              ? AppColors.accentEnd
                              : const Color(0xFF6A7A93),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        type.label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        sick ? 'Perlu bukti surat' : 'Keperluan lain',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF6A7A93),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak bergaris putus-putus untuk menambah foto bukti.
class _DashedBox extends StatelessWidget {
  const _DashedBox({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: CustomPaint(
      painter: const _DashedBorder(),
      child: Material(
        color: const Color(0x99FFFFFF),
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      ),
    ),
  );
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(.75),
          const Radius.circular(22),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFFA9BEE6);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder oldDelegate) => false;
}

/// Layar "Pengajuan terkirim!" setelah server mencatat izin/sakit.
class _SentView extends StatelessWidget {
  const _SentView({required this.leave, required this.name});

  final LeaveRequest leave;
  final String name;

  @override
  Widget build(BuildContext context) {
    final sick = leave.type == LeaveType.sick;
    final greeting = sick
        ? 'Semoga cepat sembuh${name.isEmpty ? '' : ', $name'}'
        : 'Izinmu sudah tercatat${name.isEmpty ? '' : ', $name'}';
    final rows = [
      ('Jenis', leave.type.label),
      ('Tanggal', leaveDateLabel(leave.startDate, leave.endDate)),
      ('Lampiran', leave.attachmentLabel),
      ('Dilihat admin', leave.seen ? 'Sudah' : 'Belum'),
    ];
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
            children: [
              Row(
                children: [
                  RoundIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Tutup',
                    background: AppColors.white,
                    onPressed: () => Navigator.pop(context, LeaveExit.history),
                  ),
                  const Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF1FA463),
                          ),
                          child: SizedBox.square(dimension: 8),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Tercatat',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
              SizedBox(
                height: 210,
                child: Center(
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [Color(0x8CFFFFFF), Color(0x26FFFFFF)],
                        stops: [0, .7],
                      ),
                      border: Border.all(color: const Color(0xCCFFFFFF)),
                    ),
                    child: Center(
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppGradients.accent,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x662456C7),
                              blurRadius: 36,
                              offset: Offset(0, 18),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 56,
                          color: AppColors.white,
                          semanticLabel: 'Berhasil',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Semantics(
                header: true,
                liveRegion: true,
                child: const Text(
                  'Pengajuan terkirim!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.7,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                greeting,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xD9FFFFFF),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.white),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14284682),
                      blurRadius: 20,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    for (final (i, (label, value)) in rows.indexed)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: i == 0
                            ? null
                            : const BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: Color(0xFFE8EEF7)),
                                ),
                              ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              value,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.accentEnd,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GradientPillButton(
                label: 'Lihat di Riwayat',
                onPressed: () => Navigator.pop(context, LeaveExit.history),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 44,
                child: TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xBFFFFFFF),
                    foregroundColor: AppColors.accentEnd,
                    shape: const StadiumBorder(
                      side: BorderSide(color: AppColors.white),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  onPressed: () => Navigator.pop(context, LeaveExit.home),
                  child: const Text('Kembali ke Beranda'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
