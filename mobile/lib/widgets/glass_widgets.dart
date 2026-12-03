import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

// Komponen bersama gaya "Samudra Glass": latar gradasi, kartu kaca,
// kartu gradasi, tombol pil, tombol ikon bulat, dan navigasi melayang.

/// Latar gradasi vertikal lembut dengan cahaya biru di pojok kanan atas.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child, this.glow = true});

  final Widget child;
  final bool glow;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: AppGradients.background),
    child: Stack(
      children: [
        if (glow)
          const Positioned(
            right: -150,
            top: -120,
            child: IgnorePointer(
              child: SizedBox(
                width: 360,
                height: 360,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0x5978A0EB), Color(0x0078A0EB)],
                      stops: [0, .7],
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned.fill(child: child),
      ],
    ),
  );
}

/// Kartu kaca: putih transparan, garis putih, sudut bulat, bayangan halus.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppRadius.cardLarge,
    this.color = AppColors.glassSurface,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: const BorderSide(color: AppColors.glassBorder),
    );
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, customBorder: shape, child: content);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppGradients.glassShadow,
      ),
      child: Semantics(
        button: onTap != null,
        label: semanticLabel,
        child: Material(
          color: color,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: SizedBox(width: double.infinity, child: content),
        ),
      ),
    );
  }
}

/// Kartu utama bergradasi biru dengan kilau dan garis riak samar.
class GradientCard extends StatelessWidget {
  const GradientCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
    this.radius = AppRadius.hero,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double? height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    width: double.infinity,
    decoration: BoxDecoration(
      gradient: AppGradients.card,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: AppGradients.cardShadow,
    ),
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.white),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: AppGradients.cardSheen),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _CardRipples())),
          ),
          Padding(
            padding: padding,
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: AppColors.white),
              child: IconTheme.merge(
                data: const IconThemeData(color: AppColors.white),
                child: child,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Empat garis riak samar yang memancar dari kanan atas kartu.
class _CardRipples extends CustomPainter {
  const _CardRipples();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width - 46, 30);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x33FFFFFF);
    for (final r in const [80.0, 135.0, 190.0, 245.0]) {
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(_CardRipples oldDelegate) => false;
}

/// Tombol ikon bulat. [accent] memakai gradasi biru, selain itu latar kaca.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 44,
    this.accent = false,
    this.iconSize = 20,
    this.background,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final bool accent;
  final double iconSize;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = accent
        ? AppColors.white
        : enabled
        ? AppColors.ink
        : AppColors.glassFaint;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        excludeSemantics: true,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: accent && enabled ? AppGradients.accent : null,
            color: accent
                ? (enabled ? null : AppColors.glassFaint)
                : background ?? const Color(0xA6FFFFFF),
            border: accent ? null : Border.all(color: const Color(0xE6FFFFFF)),
            boxShadow: accent && enabled
                ? AppGradients.accentShadow
                : AppGradients.iconShadow,
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: Center(
                child: Icon(icon, size: iconSize, color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol pil presensi: kapsul kaca dengan tombol bulat bergradasi di kiri.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.height = 68,
    this.background = AppColors.glassStrong,
    this.shadow = true,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final double height;
  final Color background;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final knob = height - 16;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.white),
          boxShadow: shadow ? AppGradients.floatShadow : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              child: Row(
                children: [
                  Container(
                    width: knob,
                    height: knob,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: enabled ? AppGradients.accent : null,
                      color: enabled ? null : AppColors.glassFaint,
                      boxShadow: enabled ? AppGradients.accentShadow : null,
                    ),
                    child: Icon(icon, color: AppColors.white, size: 22),
                  ),
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: enabled ? AppColors.ink : AppColors.muted,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Icon(
                      Icons.keyboard_double_arrow_right_rounded,
                      color: enabled
                          ? AppColors.glassChevron
                          : AppColors.glassFaint,
                      size: 22,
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
}

/// Item navigasi melayang.
class FloatingNavItem {
  const FloatingNavItem({
    required this.icon,
    required this.label,
    this.selectedIcon,
  });

  final Widget icon;
  final Widget? selectedIcon;
  final String label;
}

/// Navigasi bawah: kapsul melayang berisi tombol bulat 52 px.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<FloatingNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 18),
    child: Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xC7FFFFFF),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppColors.white),
            boxShadow: AppGradients.floatShadow,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (index, item) in items.indexed) ...[
                if (index > 0) const SizedBox(width: 10),
                _FloatingNavButton(
                  item: item,
                  selected: index == currentIndex,
                  onTap: () => onTap(index),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _FloatingNavButton extends StatelessWidget {
  const _FloatingNavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final FloatingNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: item.label,
    child: Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: selected ? AppGradients.accent : null,
          color: selected ? null : AppColors.glassTint,
          boxShadow: selected ? AppGradients.accentShadow : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: IconTheme(
              data: IconThemeData(
                color: selected ? AppColors.white : AppColors.ink,
                size: 22,
              ),
              child: Center(
                child: selected ? item.selectedIcon ?? item.icon : item.icon,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Chip filter berbentuk pil; yang aktif bergradasi biru.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: selected ? AppGradients.accent : null,
        color: selected ? null : const Color(0xB3FFFFFF),
        border: selected ? null : Border.all(color: AppColors.glassBorder),
        boxShadow: selected ? AppGradients.accentShadow : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? AppColors.white : AppColors.muted,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Pil kecil berwarna untuk status.
class TonePill extends StatelessWidget {
  const TonePill({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
  });

  const TonePill.success({super.key, required this.label})
    : foreground = AppColors.glassSuccessText,
      background = AppColors.glassSuccessBg;

  const TonePill.warning({super.key, required this.label})
    : foreground = AppColors.glassWarningText,
      background = AppColors.glassWarningBg;

  const TonePill.neutral({super.key, required this.label})
    : foreground = AppColors.glassNeutralText,
      background = AppColors.glassTint;

  final String label;
  final Color foreground, background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: foreground,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Avatar inisial bergradasi dengan bingkai putih.
class GradientAvatar extends StatelessWidget {
  const GradientAvatar({super.key, required this.initials, this.size = 46});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        begin: Alignment(-.77, -.64),
        end: Alignment(.77, .64),
        colors: [Color(0xFF6E9BF0), AppColors.accentEnd],
      ),
      border: Border.all(color: AppColors.white, width: 2),
      boxShadow: const [
        BoxShadow(
          color: Color(0x472456C7),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Text(
      initials,
      style: TextStyle(
        color: AppColors.white,
        fontWeight: FontWeight.w800,
        fontSize: size * .35,
      ),
    ),
  );
}

/// Lingkaran ikon kecil berwarna (mis. ikon status di baris lokasi).
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.size = 30,
    this.color = AppColors.accentEnd,
    this.background = AppColors.glassIconBg,
  });

  final IconData icon;
  final double size;
  final Color color, background;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: background),
    child: Icon(icon, size: size * .53, color: color),
  );
}

/// Judul besar ExtraBold dengan letter-spacing negatif.
class GlassTitle extends StatelessWidget {
  const GlassTitle(this.text, {super.key, this.size = 32});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(
        fontSize: size,
        height: size >= 34 ? 1.08 : 1.05,
        fontWeight: FontWeight.w800,
        letterSpacing: -.8,
        color: AppColors.ink,
      ),
    ),
  );
}

/// Pesan galat atau info berbentuk kartu kaca.
class GlassMessage extends StatelessWidget {
  const GlassMessage({super.key, required this.text, this.error = false});

  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          IconBadge(
            icon: error
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: error ? AppColors.logout : AppColors.glassSuccess,
            background: error ? AppColors.logoutBg : AppColors.glassSuccessBg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: error ? AppColors.logout : AppColors.glassSuccessText,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Tanda aplikasi: kotak bergradasi biru berikon perahu putih.
class AppMark extends StatelessWidget {
  const AppMark({super.key, this.size = 52});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: AppGradients.accent,
      borderRadius: BorderRadius.circular(size * .35),
      boxShadow: const [
        BoxShadow(
          color: Color(0x4D2456C7),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Icon(
      Icons.sailing_rounded,
      color: AppColors.white,
      size: size * .52,
    ),
  );
}

/// Logo putih bercahaya berikon perahu biru (gaya Login C).
class GlowMark extends StatelessWidget {
  const GlowMark({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logo SI-MELAYUR',
    image: true,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .36),
        gradient: const RadialGradient(
          center: Alignment(-.3, -.4),
          radius: .9,
          colors: [AppColors.white, Color(0xFFEEF3FF), Color(0xFFDCE6FF)],
          stops: [0, .7, 1],
        ),
        boxShadow: [
          BoxShadow(color: const Color(0xB3FFFFFF), blurRadius: size * .42),
          BoxShadow(
            color: const Color(0x4D3250BE),
            blurRadius: size * .3,
            offset: Offset(0, size * .14),
          ),
        ],
      ),
      child: Icon(
        Icons.sailing_outlined,
        size: size * .48,
        color: AppColors.accentEnd,
      ),
    ),
  );
}
