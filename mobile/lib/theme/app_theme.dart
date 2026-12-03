import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Palet "Samudra": header navy, aksen cyan, latar biru sangat muda.
class AppColors {
  // Header dan tombol utama gelap.
  static const navy = Color(0xFF0A2647);
  static const headerSurface = Color(0xFF12345C);
  static const headerLine = Color(0xFF2C5A86);
  static const headerMuted = Color(0xFFB7CCE3);
  static const waveLine = Color(0xFF1E4D7B);
  static const waveLineBright = Color(0xFF2C6A9E);
  static const waveRing = Color(0xFF16406B);

  // Aksen.
  static const cyan = Color(0xFF0EA5E9);
  static const onCyan = Color(0xFF04243F);
  static const cyanLight = Color(0xFF7DD3FC);
  static const navIndicator = Color(0xFFCDEBFB);
  static const paleBlue = Color(0xFFE0F2FE);
  static const link = Color(0xFF0369A1);

  // Permukaan dan teks.
  static const background = Color(0xFFF1F6FB);
  static const white = Colors.white;
  static const ink = Color(0xFF0B1B33);
  static const muted = Color(0xFF4A5D78);
  static const faint = Color(0xFF94A3B8);
  static const border = Color(0xFFE2ECF6);
  static const fieldBorder = Color(0xFFCBD5E1);

  // Status: teks di atas latar.
  static const success = Color(0xFF047857);
  static const successBg = Color(0xFFD1FAE5);
  static const warning = Color(0xFF92400E);
  static const warningBg = Color(0xFFFEF3C7);
  static const lateAccent = Color(0xFFB45309);
  static const info = Color(0xFF1E40AF);
  static const infoBg = Color(0xFFDBEAFE);
  static const danger = Color(0xFFB91C1C);
  static const dangerBg = Color(0xFFFEE2E2);
  static const whatsapp = Color(0xFF15803D);

  // Nama lama dipertahankan agar layar yang belum dirombak tetap konsisten.
  static const ocean = link;
  static const teal = cyan;
}

class AppRadius {
  static const card = 20.0;
  static const cardLarge = 24.0;
  static const button = 18.0;
}

class AppTheme {
  static const buttonHeight = 56.0;

  /// Manrope dibundel di assets/fonts (lihat pubspec.yaml), lisensi OFL.
  static const fontFamily = 'Manrope';

  static TextTheme _textTheme(TextTheme base) {
    final type = base.apply(
      fontFamily: fontFamily,
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );
    return type.copyWith(
      headlineMedium: type.headlineMedium!.copyWith(
        fontSize: 26,
        height: 1.15,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      titleLarge: type.titleLarge!.copyWith(
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      titleMedium: type.titleMedium!.copyWith(
        fontSize: 16,
        height: 1.3,
        fontWeight: FontWeight.w800,
      ),
      bodyMedium: type.bodyMedium!.copyWith(height: 1.45),
    );
  }

  static ThemeData light() {
    const colors = ColorScheme.light(
      primary: AppColors.navy,
      onPrimary: AppColors.white,
      secondary: AppColors.cyan,
      onSecondary: AppColors.onCyan,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.fieldBorder,
      outlineVariant: AppColors.border,
      error: AppColors.danger,
    );
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.button)),
    );
    const fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)),
      borderSide: BorderSide(color: AppColors.fieldBorder),
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: fontFamily,
    );
    final type = _textTheme(base.textTheme);
    final buttonText = const TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    );
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: type,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.white,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        labelStyle: const TextStyle(color: AppColors.muted),
        hintStyle: const TextStyle(color: AppColors.muted),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          borderSide: BorderSide(color: AppColors.cyan, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, buttonHeight),
          backgroundColor: AppColors.navy,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.muted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: shape,
          textStyle: buttonText,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, buttonHeight),
          backgroundColor: AppColors.cyan,
          foregroundColor: AppColors.onCyan,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.muted,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: shape,
          textStyle: buttonText.copyWith(fontSize: 17),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          foregroundColor: AppColors.navy,
          side: const BorderSide(color: AppColors.fieldBorder),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: buttonText.copyWith(fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: AppColors.link,
          textStyle: buttonText.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.white,
        selectedColor: AppColors.paleBlue,
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.ink,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        checkmarkColor: AppColors.navy,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.cardLarge)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.white,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.white,
        dialHandColor: AppColors.cyan,
        hourMinuteColor: AppColors.paleBlue,
        hourMinuteTextColor: AppColors.navy,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.cyan,
        linearTrackColor: AppColors.border,
      ),
    );
  }
}
