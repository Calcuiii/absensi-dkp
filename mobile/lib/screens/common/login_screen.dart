import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../services/pj_contact.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_widgets.dart';

/// Halaman masuk Samudra Glass (Login C · kartu cahaya).
/// Hanya tampilan; alur login ada di pemanggil.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.onSignIn, this.busy = false, this.error});

  final VoidCallback? onSignIn;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final screen = MediaQuery.sizeOf(context).height;
    final heroHeight = (screen - insets.top - insets.bottom - 230).clamp(
      440.0,
      600.0,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppGradients.page),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(14, insets.top + 12, 14, 0),
                  child: SizedBox(height: heroHeight, child: const LoginHero()),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(22, 30, 22, insets.bottom + 24),
                  child: _SignInPanel(
                    onSignIn: onSignIn,
                    busy: busy,
                    error: error,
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

/// Kartu cahaya: gradien terang ke biru, tiga halo, dan logo putih bercahaya.
/// Dipakai juga oleh splash ([showCopy] = false).
class LoginHero extends StatelessWidget {
  const LoginHero({super.key, this.showCopy = true, this.radius = 32});

  final bool showCopy;
  final double radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    position: DecorationPosition.background,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: AppGradients.heroShadow,
    ),
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.white),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(gradient: AppGradients.loginHero),
            ),
            // Titik tengah halo di ~59% tinggi kartu, seperti mockup.
            const Align(
              alignment: Alignment(0, .18),
              child: OverflowBox(maxWidth: 460, maxHeight: 460, child: _Halo()),
            ),
            if (showCopy)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 30),
                child: Column(
                  children: [
                    Semantics(
                      header: true,
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            text: 'Presensi magang\n',
                            children: [
                              TextSpan(
                                text: 'jadi lebih ringan',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.accentEnd,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 32,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.8,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'SI‑MELAYUR · DKP JAWA TIMUR',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                        color: AppColors.muted,
                      ),
                    ),
                    const Spacer(),
                    const _AudiencePill(),
                    const SizedBox(height: 14),
                    const Text(
                      'Catat masuk dan pulang dari area kantor, pantau '
                      'riwayatmu, dan kabari PJ saat izin atau sakit.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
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

class _Halo extends StatelessWidget {
  const _Halo();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 460,
    height: 460,
    child: Stack(
      alignment: Alignment.center,
      children: [
        _ring(460, fill: 0, border: .35),
        _ring(320, fill: .06, border: .45),
        _ring(190, fill: .14, border: .55),
        const GlowMark(),
      ],
    ),
  );

  Widget _ring(double size, {required double fill, required double border}) =>
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: fill),
          border: Border.all(color: Colors.white.withValues(alpha: border)),
        ),
      );
}

class _AudiencePill extends StatelessWidget {
  const _AudiencePill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .28),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Colors.white.withValues(alpha: .6)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.white,
          ),
        ),
        const SizedBox(width: 6),
        const Flexible(
          child: Text(
            'Khusus peserta magang/PKL',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.white,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SignInPanel extends StatelessWidget {
  const _SignInPanel({
    required this.onSignIn,
    required this.busy,
    required this.error,
  });

  final VoidCallback? onSignIn;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final enabled = !busy && onSignIn != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: enabled ? 1 : .6,
          child: Container(
            height: 60,
            decoration: BoxDecoration(
              gradient: AppGradients.accent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: enabled ? AppGradients.accentShadow : null,
            ),
            child: OutlinedButton(
              onPressed: busy ? null : onSignIn,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
                foregroundColor: AppColors.white,
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                side: BorderSide.none,
                shape: const StadiumBorder(),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.white,
                    ),
                    child: busy
                        ? const Padding(
                            padding: EdgeInsets.all(7),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const CustomPaint(painter: _GoogleMarkPainter()),
                  ),
                  const SizedBox(width: 12),
                  const Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Masuk dengan Google',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (busy) ...[
          const SizedBox(height: 14),
          const LinearProgressIndicator(
            borderRadius: BorderRadius.all(Radius.circular(99)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Sedang masuk dan memeriksa akses...',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.muted,
            ),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 14),
          GlassMessage(text: error!, error: true),
        ],
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => openLoginHelp(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.accentEnd),
            child: const Text(
              'Belum bisa masuk? Hubungi PJ',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.accentEnd,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tanda "G" sederhana berwarna Google, digambar tanpa aset tambahan.
class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .2;
    final stroke = size.shortestSide * .088;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    const deg = math.pi / 180;
    // Sudut mulai dari arah jam 3, searah jarum jam.
    for (final (color, start, sweep) in [
      (const Color(0xFF4285F4), -10.0, 55.0), // biru: kanan bawah
      (const Color(0xFF34A853), 45.0, 90.0), // hijau: bawah
      (const Color(0xFFFBBC05), 135.0, 90.0), // kuning: kiri
      (const Color(0xFFEA4335), 225.0, 95.0), // merah: atas
    ]) {
      paint.color = color;
      canvas.drawArc(rect, start * deg, sweep * deg, false, paint);
    }
    // Palang biru horizontal.
    canvas.drawRect(
      Rect.fromLTWH(
        center.dx - .5,
        center.dy - stroke / 2,
        radius + stroke / 2 + .5,
        stroke,
      ),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(_GoogleMarkPainter oldDelegate) => false;
}
