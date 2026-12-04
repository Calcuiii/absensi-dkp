import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_theme.dart';

// ============================================================
// HEADER NAVY BERMOTIF GELOMBANG
// ============================================================

/// Header navy dengan motif garis gelombang dan lingkaran outline.
///
/// Status bar ikut tertutup header: padding atas ditambah tinggi status bar.
class SamudraHeader extends StatelessWidget {
  const SamudraHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 24, 20, 24),
    this.waves = false,
    this.rings = const [70],
    this.ringOffset = const Offset(40, 20),
  });

  final Widget child;
  final EdgeInsets padding;

  /// Tiga garis gelombang di bagian bawah header.
  final bool waves;

  /// Jari-jari lingkaran outline; kosongkan untuk tanpa lingkaran.
  final List<double> rings;

  /// Pusat lingkaran diukur dari pojok kanan atas (dx dari kanan, dy dari atas).
  final Offset ringOffset;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.card),
      child: CustomPaint(
        painter: SamudraWavePainter(
          waves: waves,
          rings: rings,
          ringOffset: ringOffset,
        ),
        child: Padding(
          padding: padding.copyWith(top: padding.top + top),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: AppColors.white),
            child: IconTheme.merge(
              data: const IconThemeData(color: AppColors.white),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class SamudraWavePainter extends CustomPainter {
  const SamudraWavePainter({
    this.waves = true,
    this.rings = const [90, 60],
    this.ringOffset = const Offset(40, 20),
  });

  final bool waves;
  final List<double> rings;
  final Offset ringOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (rings.isNotEmpty) {
      final center = Offset(size.width - ringOffset.dx, ringOffset.dy);
      stroke.color = AppColors.waveRing;
      for (final radius in rings) {
        canvas.drawCircle(center, radius, stroke);
      }
    }
    if (!waves) return;
    // Tiga kurva sejajar seperti mockup (390 px): naik-turun lembut.
    final scale = size.width / 390;
    final base = size.height - 120;
    final colors = [
      AppColors.waveLine,
      AppColors.waveLine,
      AppColors.waveLineBright,
    ];
    for (var i = 0; i < 3; i++) {
      final y = base + i * 25.0;
      final path = Path()
        ..moveTo(-10, y)
        ..cubicTo(60 * scale, y - 30, 120 * scale, y + 30, 200 * scale, y)
        ..cubicTo(
          280 * scale,
          y - 30,
          330 * scale,
          y - 30,
          size.width + 10,
          y - 5,
        );
      stroke.color = colors[i];
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(SamudraWavePainter oldDelegate) =>
      oldDelegate.waves != waves ||
      oldDelegate.rings != rings ||
      oldDelegate.ringOffset != ringOffset;
}

/// Menggeser isi ke atas agar kartu pertama menumpuk ke header.
///
/// Flutter tidak punya margin negatif; ruang kosong setara [overlap]
/// tertinggal di bawah isi, jadi pakai di dalam daftar yang bisa digulir.
class OverlapBody extends StatelessWidget {
  const OverlapBody({super.key, required this.overlap, required this.child});

  final double overlap;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Transform.translate(offset: Offset(0, -overlap), child: child);
}

/// Kartu putih yang melayang di atas header (dengan bayangan lembut).
class FloatingCard extends StatelessWidget {
  const FloatingCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = AppRadius.cardLarge,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x240A2647),
          blurRadius: 32,
          offset: Offset(0, 12),
        ),
      ],
    ),
    child: child,
  );
}

/// Kartu putih polos untuk isi di bawah header.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppRadius.card,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

// ============================================================
// TOMBOL & CHIP DI HEADER
// ============================================================

/// Tombol kotak di header (latar #12345C, garis #2C5A86).
class HeaderIconButton extends StatelessWidget {
  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.label,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: AppColors.white),
        if (label != null) ...[
          const SizedBox(width: 6),
          Text(
            label!,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ],
    );
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.headerSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.headerLine),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            height: 44,
            width: label == null ? 44 : null,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: label == null ? 0 : 14),
              child: Center(child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chip pil di header navy; terpilih = cyan muda.
class HeaderChip extends StatelessWidget {
  const HeaderChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 40,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? AppColors.cyanLight : AppColors.headerSurface,
      shape: StadiumBorder(
        side: selected
            ? BorderSide.none
            : const BorderSide(color: AppColors.headerLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          height: height,
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.navy : AppColors.white,
                fontSize: height < 40 ? 13 : 14,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Kotak angka kecil di header (latar #12345C).
class HeaderStat extends StatelessWidget {
  const HeaderStat({
    super.key,
    required this.value,
    required this.label,
    this.valueColor = AppColors.white,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.headerSurface,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: AppColors.headerMuted, fontSize: 12),
        ),
      ],
    ),
  );
}

/// Tombol kembali kotak 44 px untuk header tanpa AppBar.
class HeaderBackButton extends StatelessWidget {
  const HeaderBackButton({super.key, this.light = false});

  /// true = tombol putih di atas peta.
  final bool light;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Kembali',
    child: Material(
      color: light ? AppColors.white : AppColors.headerSurface,
      elevation: light ? 4 : 0,
      shadowColor: const Color(0x400A2647),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: light
            ? BorderSide.none
            : const BorderSide(color: AppColors.headerLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).maybePop(),
        child: SizedBox.square(
          dimension: 44,
          child: Icon(
            Icons.arrow_back_rounded,
            color: light ? AppColors.ink : AppColors.white,
            semanticLabel: 'Kembali',
          ),
        ),
      ),
    ),
  );
}

// ============================================================
// CHIP STATUS
// ============================================================

enum StatusTone { success, warning, info, neutral, danger }

(Color, Color) statusToneColors(StatusTone tone) => switch (tone) {
  StatusTone.success => (AppColors.success, AppColors.successBg),
  StatusTone.warning => (AppColors.warning, AppColors.warningBg),
  StatusTone.info => (AppColors.info, AppColors.infoBg),
  StatusTone.danger => (AppColors.danger, AppColors.dangerBg),
  StatusTone.neutral => (AppColors.muted, const Color(0xFFF1F5F9)),
};

StatusTone toneFor(AttendanceStatus status) => switch (status) {
  AttendanceStatus.onTime => StatusTone.success,
  AttendanceStatus.late => StatusTone.warning,
  AttendanceStatus.permission => StatusTone.info,
  AttendanceStatus.empty => StatusTone.neutral,
};

String shortStatusLabel(AttendanceStatus status) => switch (status) {
  AttendanceStatus.onTime => 'Tepat',
  AttendanceStatus.late => 'Terlambat',
  AttendanceStatus.permission => 'Izin',
  AttendanceStatus.empty => 'Belum',
};

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.tone});

  factory StatusChip.forStatus(AttendanceStatus status, {String? label}) =>
      StatusChip(
        label: label ?? shortStatusLabel(status),
        tone: toneFor(status),
      );

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = statusToneColors(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800),
      ),
    );
  }
}

// ============================================================
// AVATAR, RING, PROGRES
// ============================================================

String initialsOf(String name) {
  final parts = name
      .replaceAll(RegExp(r',.*$'), '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    return parts.first
        .substring(0, math.min(2, parts.first.length))
        .toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.size = 42,
    this.radius,
    this.background = AppColors.paleBlue,
    this.foreground = AppColors.navy,
  });

  final String name;
  final double size;

  /// null = lingkaran penuh.
  final double? radius;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius ?? size / 2),
      ),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w800,
          fontSize: size * .36,
        ),
      ),
    ),
  );
}

class RingProgress extends StatelessWidget {
  const RingProgress({
    super.key,
    required this.value,
    required this.label,
    required this.semanticsLabel,
    this.size = 84,
    this.stroke = 10,
    this.color = AppColors.cyan,
    this.track = AppColors.border,
    this.labelColor = AppColors.ink,
  });

  final double value;
  final String label;
  final String semanticsLabel;
  final double size;
  final double stroke;
  final Color color;
  final Color track;
  final Color labelColor;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticsLabel,
    child: ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(
            value: value.clamp(0, 1).toDouble(),
            stroke: stroke,
            color: color,
            track: track,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: labelColor,
                fontWeight: FontWeight.w800,
                fontSize: size * .22,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.value,
    required this.stroke,
    required this.color,
    required this.track,
  });

  final double value;
  final double stroke;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.color != color;
}

class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.value,
    this.color = AppColors.navy,
    this.semanticsLabel,
  });

  final double value;
  final Color color;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: LinearProgressIndicator(
      value: value.clamp(0, 1).toDouble(),
      minHeight: 8,
      color: color,
      backgroundColor: AppColors.border,
      semanticsLabel: semanticsLabel,
    ),
  );
}

// ============================================================
// TEKS KECIL BERULANG
// ============================================================

/// Label huruf kapital kecil, misalnya "MASUK" atau "MINGGU INI".
class CapsLabel extends StatelessWidget {
  const CapsLabel(this.text, {super.key, this.color = AppColors.muted});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      color: color,
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: .4,
    ),
  );
}

/// Baris "label ........ nilai".
class ValueRow extends StatelessWidget {
  const ValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor = AppColors.ink,
    this.bold = true,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 14),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          color: valueColor,
          fontSize: 14,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
        ),
      ),
    ],
  );
}

/// Judul bagian 17 px dengan tautan opsional di kanan.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
      ),
      if (action != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: Text(action!),
        ),
    ],
  );
}

// ============================================================
// FORMAT WAKTU (WIB) UNTUK DATA CONTOH
// ============================================================

DateTime nowWib() => DateTime.now().toUtc().add(const Duration(hours: 7));

const _monthsShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];
const _monthsLong = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
const _daysShort = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];

String monthName(int month) => _monthsLong[month - 1];
String monthShort(int month) => _monthsShort[month - 1];
String weekdayShort(DateTime date) => _daysShort[date.weekday - 1];

/// Membaca tanggal contoh seperti "26 Okt 2026" atau "10 Oktober 2026".
DateTime? parseIndonesianDate(String text) {
  final parts = text.trim().split(RegExp(r'\s+'));
  if (parts.length != 3) return null;
  final day = int.tryParse(parts[0]);
  final year = int.tryParse(parts[2]);
  final key = parts[1].toLowerCase();
  final month = _monthsLong.indexWhere((m) => m.toLowerCase() == key) + 1 > 0
      ? _monthsLong.indexWhere((m) => m.toLowerCase() == key) + 1
      : _monthsShort.indexWhere((m) => m.toLowerCase() == key) + 1;
  if (day == null || year == null || month == 0) return null;
  return DateTime(year, month, day);
}

/// "07.45" → menit sejak tengah malam.
int? minutesOf(String time) {
  final match = RegExp(r'^(\d{1,2})[.:](\d{2})$').firstMatch(time.trim());
  if (match == null) return null;
  return int.parse(match[1]!) * 60 + int.parse(match[2]!);
}

String formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}.${(minutes % 60).toString().padLeft(2, '0')}';

/// Jam masuk contoh: 07.30 WIB.
const kCheckInDeadline = 7 * 60 + 30;
const kCheckOutTime = 15 * 60 + 30;

int lateMinutes(String checkIn) {
  final value = minutesOf(checkIn);
  if (value == null) return 0;
  return math.max(0, value - kCheckInDeadline);
}

String durationLabel(String checkIn, String checkOut) {
  final start = minutesOf(checkIn);
  final end = minutesOf(checkOut);
  if (start == null || end == null || end < start) return '';
  final span = end - start;
  return '${span ~/ 60} jam ${span % 60} menit';
}
