import 'package:flutter/material.dart';

abstract final class AdminColors {
  static const ocean = Color(0xFF1E5AA8);
  static const navy = Color(0xFF0C2340);
  static const background = Color(0xFFF3F7FC);
  static const paleBlue = Color(0xFFE8F0FB);
  static const white = Colors.white;
  static const muted = Color(0xFF5B7A9D);
  static const success = Color(0xFF08796A);
  static const danger = Color(0xFFB91C1C);
  static const warning = Color(0xFFC2410C);
  static const grey = Color(0xFF64748B);
  static const border = Color(0xFFD8E3F0);
}

final adminTheme = ThemeData(
  useMaterial3: true,
  fontFamily: 'Manrope',
  colorScheme: ColorScheme.fromSeed(seedColor: AdminColors.ocean).copyWith(
    primary: AdminColors.ocean,
    onPrimary: AdminColors.white,
    surface: AdminColors.white,
    onSurface: AdminColors.navy,
    error: AdminColors.danger,
  ),
  scaffoldBackgroundColor: AdminColors.background,
  appBarTheme: const AppBarTheme(
    backgroundColor: AdminColors.background,
    foregroundColor: AdminColors.navy,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: TextStyle(
      fontFamily: 'Manrope',
      color: AdminColors.navy,
      fontSize: 20,
      fontWeight: FontWeight.w800,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AdminColors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    hintStyle: const TextStyle(color: AdminColors.muted, fontSize: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AdminColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AdminColors.border),
    ),
  ),
  cardTheme: CardThemeData(
    color: AdminColors.white,
    elevation: 0,
    margin: EdgeInsets.zero,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(24),
      side: const BorderSide(color: AdminColors.border, width: 0.7),
    ),
  ),
  dividerTheme: const DividerThemeData(color: AdminColors.border, thickness: 1),
  chipTheme: ChipThemeData(
    backgroundColor: AdminColors.paleBlue,
    selectedColor: AdminColors.ocean,
    checkmarkColor: AdminColors.white,
    labelStyle: const TextStyle(
      fontFamily: 'Manrope',
      color: AdminColors.navy,
      fontSize: 12,
      fontWeight: FontWeight.w700,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    side: const BorderSide(color: AdminColors.border),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: AdminColors.white,
    elevation: 0,
    height: 68,
    indicatorColor: AdminColors.paleBlue,
    labelTextStyle: WidgetStateProperty.resolveWith((states) {
      final selected = states.contains(WidgetState.selected);
      return TextStyle(
        color: selected ? AdminColors.ocean : AdminColors.muted,
        fontSize: 11,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      );
    }),
    iconTheme: WidgetStateProperty.resolveWith((states) {
      final selected = states.contains(WidgetState.selected);
      return IconThemeData(
        color: selected ? AdminColors.ocean : AdminColors.muted,
        size: selected ? 23 : 22,
      );
    }),
  ),
);

class AdminCard extends StatelessWidget {
  const AdminCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: SizedBox(
      width: double.infinity,
      child: Padding(padding: padding, child: child),
    ),
  );
}
