import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'common_widgets.dart';

class MarinePanel extends StatelessWidget {
  const MarinePanel({
    super.key,
    required this.child,
    this.dark = false,
    this.radius = 24,
  });

  final Widget child;
  final bool dark;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [AppColors.headerSurface, AppColors.navy]
              : const [
                  AppColors.background,
                  AppColors.paleBlue,
                  AppColors.navIndicator,
                ],
        ),
      ),
      child: CustomPaint(
        painter: _CurrentPainter(dark: dark),
        child: child,
      ),
    ),
  );
}

class _CurrentPainter extends CustomPainter {
  const _CurrentPainter({required this.dark});

  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .87, size.height * .44);
    final span = math.min(size.width, size.height * 1.8);
    final fill = Paint()
      ..color = (dark ? AppColors.cyan : AppColors.white).withValues(
        alpha: dark ? .07 : .28,
      );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = (dark ? AppColors.cyan : AppColors.ocean).withValues(
        alpha: dark ? .15 : .10,
      );
    canvas.drawCircle(center, span * .32, fill);
    for (final ratio in [.37, .45, .54]) {
      final oval = Rect.fromCircle(center: center, radius: span * ratio);
      canvas.drawArc(oval, -.95, 3.55, false, stroke);
    }
  }

  @override
  bool shouldRepaint(_CurrentPainter oldDelegate) => oldDelegate.dark != dark;
}

class LayurIllustration extends StatelessWidget {
  const LayurIllustration({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final cachePixels = (size * MediaQuery.devicePixelRatioOf(context)).ceil();
    return Image.asset(
      'assets/brand/layur-mascot.png',
      width: size,
      height: size,
      cacheWidth: math.min(cachePixels, 640),
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) =>
          SizedBox.square(dimension: size),
    );
  }
}

class BrandMasthead extends StatelessWidget {
  const BrandMasthead({super.key, this.action});

  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const AppLogo(size: 38),
      const SizedBox(width: 10),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SI-MELAYUR',
              style: TextStyle(
                color: AppColors.navy,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'DKP Jawa Timur',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
      if (action != null) ...[const SizedBox(width: 8), action!],
    ],
  );
}

class AttendanceCover extends StatelessWidget {
  const AttendanceCover({
    super.key,
    required this.date,
    required this.name,
    required this.inProgress,
    required this.completed,
  });

  final String date;
  final String name;
  final bool inProgress;
  final bool completed;

  @override
  Widget build(BuildContext context) => MarinePanel(
    radius: 20,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < 254 ||
              MediaQuery.textScalerOf(context).scale(14) > 18;
          final size = math.min(154.0, constraints.maxWidth * .44);
          final text = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 7),
              Semantics(
                header: true,
                child: Text(
                  'Presensi hari ini',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontSize: 26, letterSpacing: -.7),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                name,
                style: const TextStyle(fontSize: 13, color: AppColors.navy),
              ),
              if (inProgress || completed) ...[
                const SizedBox(height: 6),
                Text(
                  completed ? 'Presensi lengkap' : 'Jam masuk tercatat',
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          );
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                text,
                Align(
                  alignment: Alignment.centerRight,
                  child: LayurIllustration(size: size),
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: text),
              const SizedBox(width: 4),
              LayurIllustration(size: size),
            ],
          );
        },
      ),
    ),
  );
}
