import 'package:flutter/material.dart';

import '../models/leave.dart';
import '../theme/app_theme.dart';
import 'glass_widgets.dart';

/// Warna penanda izin/sakit, sama dengan legenda di kartu Riwayat.
abstract final class LeaveColors {
  static const sickBg = Color(0xFFEDE7FB);
  static const sickText = Color(0xFF5532A8);
  static const sickDot = Color(0xFFC9B5FA);
  static const permitBg = AppColors.glassWarningBg;
  static const permitText = AppColors.glassWarningText;
  static const permitDot = Color(0xFFFFD27A);
  static const lateBg = Color(0xFFFDE7E2);
  static const lateText = Color(0xFFC2452F);
  static const lateDot = Color(0xFFFF9B85);

  static Color dot(LeaveType type) =>
      type == LeaveType.sick ? sickDot : permitDot;
  static Color text(LeaveType type) =>
      type == LeaveType.sick ? sickText : permitText;
  static Color background(LeaveType type) =>
      type == LeaveType.sick ? sickBg : permitBg;
}

/// Pil "Sakit"/"Izin" untuk daftar riwayat dan admin.
class LeaveTypePill extends StatelessWidget {
  const LeaveTypePill(this.type, {super.key});

  final LeaveType type;

  @override
  Widget build(BuildContext context) => TonePill(
    label: type.label,
    foreground: LeaveColors.text(type),
    background: LeaveColors.background(type),
  );
}

/// Tombol pil biru bergradasi (aksi utama izin/sakit).
class GradientPillButton extends StatelessWidget {
  const GradientPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 58,
    this.fontSize = 16,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double fontSize;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null ? .55 : 1,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: AppGradients.accent,
            border: Border.all(color: const Color(0x99FFFFFF)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x522456C7),
                blurRadius: 26,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (busy)
                      const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.white,
                        ),
                      )
                    else if (icon != null)
                      Icon(icon, size: fontSize + 4, color: AppColors.white),
                    if (busy || icon != null) const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: fontSize,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tanggal singkat "5 Des" atau rentang "3–4 Des" / "30 Nov–2 Des".
String leaveRange(DateTime start, DateTime end, String Function(int) month) {
  if (start == end) return '${start.day} ${month(start.month)}';
  if (start.month == end.month && start.year == end.year) {
    return '${start.day}–${end.day} ${month(end.month)}';
  }
  return '${start.day} ${month(start.month)}–${end.day} ${month(end.month)}';
}
