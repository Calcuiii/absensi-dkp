import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../services/pj_contact.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_widgets.dart';

/// Halaman masuk peserta Samudra Glass (Login C · kartu cahaya).
/// Hanya tampilan; alur login ada di pemanggil.
class LoginScreen extends StatelessWidget {
  const LoginScreen({
    super.key,
    this.onSignIn,
    this.busy = false,
    this.error,
    this.onOpenAdmin,
    this.adminHint = false,
  });

  final VoidCallback? onSignIn;
  final bool busy;
  final String? error;

  /// Membuka halaman Akses Administrator. Tautan footer disembunyikan bila null.
  final VoidCallback? onOpenAdmin;

  /// Tampilkan tombol ke Akses Administrator di bawah pesan galat.
  final bool adminHint;

  @override
  Widget build(BuildContext context) => LoginLayout(
    hero: const LoginHero(),
    panel: GoogleSignInPanel(
      onSignIn: onSignIn,
      busy: busy,
      error: error,
      errorAction: adminHint && onOpenAdmin != null
          ? TextButton.icon(
              onPressed: busy ? null : onOpenAdmin,
              icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
              label: const Text('Buka Akses Administrator'),
            )
          : null,
      below: Center(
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
    ),
    footer: _LoginFooter(onOpenAdmin: busy ? null : onOpenAdmin),
  );
}

/// Kerangka halaman masuk: latar terang, kartu cahaya, panel tombol, footer.
class LoginLayout extends StatelessWidget {
  const LoginLayout({
    super.key,
    required this.hero,
    required this.panel,
    this.top,
    this.footer,
    this.compactHero = false,
  });

  final Widget hero;
  final Widget panel;
  final Widget? top;
  final Widget? footer;

  /// Kartu cahaya lebih pendek agar konten panel yang panjang tetap terlihat.
  final bool compactHero;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final screen = MediaQuery.sizeOf(context).height;
    final heroHeight = compactHero
        ? (screen * .42).clamp(330.0, 420.0)
        : (screen - insets.top - insets.bottom - 280).clamp(440.0, 600.0);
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
                if (top != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(12, insets.top + 4, 12, 0),
                    child: Align(alignment: Alignment.centerLeft, child: top),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    14,
                    top == null ? insets.top + 12 : 4,
                    14,
                    0,
                  ),
                  child: SizedBox(height: heroHeight, child: hero),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 30, 22, 0),
                  child: panel,
                ),
                if (footer != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
                    child: footer,
                  ),
                SizedBox(height: insets.bottom + 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Footer tipis ala situs SI-MELAYUR: hak cipta dan tautan Akses Administrator.
class _LoginFooter extends StatelessWidget {
  const _LoginFooter({required this.onOpenAdmin});

  final VoidCallback? onOpenAdmin;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(top: 4),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: Color(0x2E4E5F7A))),
    ),
    child: Row(
      children: [
        const Expanded(
          child: Text(
            '© 2026 DKP Provinsi Jawa Timur',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF7A8AA3),
            ),
          ),
        ),
        if (onOpenAdmin != null)
          TextButton(
            onPressed: onOpenAdmin,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.muted,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(48, 40),
            ),
            child: const Text(
              'Akses Administrator',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    ),
  );
}

/// Kartu cahaya: gradien terang ke biru, tiga halo, dan logo putih bercahaya.
/// Dipakai juga oleh splash ([showCopy] = false).
class LoginHero extends StatelessWidget {
  const LoginHero({
    super.key,
    this.showCopy = true,
    this.admin = false,
    this.compact = false,
    this.radius = 32,
  });

  final bool showCopy;

  /// Varian Akses Administrator: label, judul, dan teks untuk PJ/admin.
  final bool admin;

  /// Kartu pendek: halo dan logo mengecil dan diletakkan di antara judul dan
  /// teks agar tidak menimpa judul.
  final bool compact;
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
            if (!compact || !showCopy)
              const Align(
                alignment: Alignment(0, .18),
                child: OverflowBox(
                  maxWidth: 460,
                  maxHeight: 460,
                  child: _Halo(),
                ),
              ),
            if (showCopy)
              Padding(
                padding: EdgeInsets.fromLTRB(24, admin ? 40 : 24, 24, 30),
                child: Column(
                  children: [
                    if (admin) ...[
                      const _AdminBadge(),
                      const SizedBox(height: 12),
                    ] else ...[
                      const _InstitutionLogos(),
                      const SizedBox(height: 16),
                    ],
                    Semantics(
                      header: true,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            text: admin
                                ? 'Panel PJ & Admin\n'
                                : 'Presensi magang\n',
                            children: [
                              TextSpan(
                                text: admin
                                    ? 'SI\u2011MELAYUR'
                                    : 'jadi lebih ringan',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.accentEnd,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 32,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.8,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
                    if (!admin) ...[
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
                    ],
                    if (compact)
                      const Expanded(
                        child: Center(
                          child: OverflowBox(
                            maxWidth: 280,
                            maxHeight: 280,
                            child: _Halo(scale: .6),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    if (!admin) ...[
                      const _AudiencePill(),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      admin
                          ? 'Pantau kehadiran peserta, data presensi, dan rekap.'
                          : 'Catat masuk dan pulang dari area kantor, pantau '
                                'riwayatmu, dan kabari PJ saat izin atau sakit.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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
  const _Halo({this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 460 * scale,
    height: 460 * scale,
    child: Stack(
      alignment: Alignment.center,
      children: [
        _ring(460 * scale, fill: 0, border: .35),
        _ring(320 * scale, fill: .06, border: .45),
        _ring(190 * scale, fill: .14, border: .55),
        GlowMark(size: scale < 1 ? 72 : 96),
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

class _InstitutionLogos extends StatelessWidget {
  const _InstitutionLogos();

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Logo Pemerintah Provinsi Jawa Timur dan DKP Jawa Timur',
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/brand/pemprov-jatim.png', width: 26, height: 36),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 9),
            child: SizedBox(
              width: 1,
              height: 24,
              child: ColoredBox(color: Color(0xFFCAD5E8)),
            ),
          ),
          Image.asset(
            'assets/brand/dkp-jatim.png',
            width: 64,
            height: 36,
            fit: BoxFit.cover,
          ),
        ],
      ),
    ),
  );
}

class _AdminBadge extends StatelessWidget {
  const _AdminBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0x1A2456C7),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: const Color(0x402456C7)),
    ),
    child: const Text(
      'AKSES ADMINISTRATOR',
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.6,
        color: AppColors.accentEnd,
      ),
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

/// Tombol "Masuk dengan Google" beserta status loading dan galat.
class GoogleSignInPanel extends StatelessWidget {
  const GoogleSignInPanel({
    super.key,
    required this.onSignIn,
    required this.busy,
    required this.error,
    this.errorAction,
    this.below,
  });

  final VoidCallback? onSignIn;
  final bool busy;
  final String? error;

  /// Aksi tambahan di bawah pesan galat (mis. ke Akses Administrator).
  final Widget? errorAction;

  /// Konten di bawah tombol (tautan bantuan atau catatan).
  final Widget? below;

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
          if (errorAction != null) Center(child: errorAction),
        ],
        if (below != null) ...[const SizedBox(height: 10), below!],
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
