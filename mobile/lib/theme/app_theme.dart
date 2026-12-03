import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Palet "Samudra Glass": latar gradasi biru muda, kartu kaca putih,
/// kartu utama bergradasi biru, dan aksen biru.
class AppColors {
  // Latar gradasi.
  static const glassTop = Color(0xFFF5F8FD);
  static const glassMid = Color(0xFFE4ECF8);
  static const glassBottom = Color(0xFFD6E2F4);

  // Kaca.
  static const glassSurface = Color(0xBFFFFFFF); // putih alpha 0.75
  static const glassStrong = Color(0xD1FFFFFF); // putih alpha 0.82
  static const glassBorder = Color(0xF2FFFFFF);
  static const glassTint = Color(0xFFEEF3FB);
  static const glassIconBg = Color(0xFFE2EBFB);
  static const glassDivider = Color(0xFFE6ECF5);
  static const glassFaint = Color(0xFF9AA8BE);
  static const glassChevron = Color(0xFF9AB4E6);

  // Kartu utama dan aksen.
  static const cardStart = Color(0xFF6A98EE);
  static const cardMid = Color(0xFF2F64D6);
  static const cardEnd = Color(0xFF1B44A8);
  static const cardMidLight = Color(0xFF3A6FDC);
  static const accentStart = Color(0xFF5A8BEA);
  static const accentEnd = Color(0xFF2456C7);
  static const onCardMuted = Color(0xFFDCE7FF);
  static const onCardSoft = Color(0xFFE3ECFF);
  static const sunny = Color(0xFFFFD36B);

  // Status gaya kaca.
  static const glassSuccess = Color(0xFF11875A);
  static const glassSuccessBg = Color(0xFFDDF4EA);
  static const glassSuccessText = Color(0xFF0C6B47);
  static const glassWarningBg = Color(0xFFFFF1D6);
  static const glassWarningText = Color(0xFF8A5300);
  static const glassNeutralText = Color(0xFF3D4F6B);
  static const logout = Color(0xFFB42318);
  static const logoutBg = Color(0xFFFDECEA);

  // Nama lama tetap dipakai layar demo dan admin; nilainya diselaraskan.
  static const navy = accentEnd;
  static const headerSurface = Color(0x2EFFFFFF);
  static const headerLine = Color(0x59FFFFFF);
  static const headerMuted = onCardMuted;
  static const waveLine = Color(0x26FFFFFF);
  static const waveLineBright = Color(0x40FFFFFF);
  static const waveRing = Color(0x1FFFFFFF);

  static const cyan = Color(0xFF0EA5E9);
  static const onCyan = Color(0xFF04243F);
  static const cyanLight = Color(0xFF7DD3FC);
  static const navIndicator = glassIconBg;
  static const paleBlue = glassIconBg;
  static const link = Color(0xFF1F4FB5);

  static const background = glassTop;
  static const white = Colors.white;
  static const ink = Color(0xFF0B1B33);
  static const muted = Color(0xFF4E5F7A);
  static const faint = Color(0xFF94A3B8);
  static const border = Color(0xFFE2ECF6);
  static const fieldBorder = Color(0xFFCBD5E1);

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

  static const ocean = link;
  static const teal = cyan;
}

class AppRadius {
  static const card = 22.0;
  static const cardLarge = 24.0;
  static const hero = 30.0;
  static const button = 999.0;
}

/// Gradasi dan bayangan bersama Samudra Glass.
class AppGradients {
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.glassTop, AppColors.glassMid, AppColors.glassBottom],
    stops: [0, .55, 1],
  );

  /// Kartu utama, setara `linear-gradient(160deg, ...)`.
  static const card = LinearGradient(
    begin: Alignment(-.34, -.94),
    end: Alignment(.34, .94),
    colors: [AppColors.cardStart, AppColors.cardMidLight, AppColors.accentEnd],
    stops: [0, .5, 1],
  );

  /// Kilau putih lembut di kanan atas kartu utama.
  static const cardSheen = RadialGradient(
    center: Alignment(.7, -.6),
    radius: .9,
    colors: [Color(0x61FFFFFF), Color(0x00FFFFFF)],
    stops: [0, .47],
  );

  /// Tombol aksen, setara `linear-gradient(140deg, ...)`.
  static const accent = LinearGradient(
    begin: Alignment(-.64, -.77),
    end: Alignment(.64, .77),
    colors: [AppColors.accentStart, AppColors.accentEnd],
  );

  /// Kartu hero login/splash: terang di atas, turun ke biru kartu.
  static const loginHero = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFF7FAFF),
      AppColors.glassIconBg,
      Color(0xFF9DBBF3),
      AppColors.accentStart,
      AppColors.cardMid,
    ],
    stops: [0, .26, .55, .8, 1],
  );

  /// Latar terang halaman login/splash.
  static const page = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.glassTop, AppColors.glassMid],
  );

  static const heroShadow = [
    BoxShadow(color: Color(0x2E1E46AA), blurRadius: 34, offset: Offset(0, 16)),
  ];

  static const cardShadow = [
    BoxShadow(color: Color(0x381E46AA), blurRadius: 34, offset: Offset(0, 16)),
  ];
  static const accentShadow = [
    BoxShadow(color: Color(0x592456C7), blurRadius: 14, offset: Offset(0, 6)),
  ];
  static const glassShadow = [
    BoxShadow(color: Color(0x14284682), blurRadius: 20, offset: Offset(0, 8)),
  ];
  static const iconShadow = [
    BoxShadow(color: Color(0x1A284682), blurRadius: 14, offset: Offset(0, 4)),
  ];
  static const floatShadow = [
    BoxShadow(color: Color(0x24284682), blurRadius: 24, offset: Offset(0, 10)),
  ];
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
      displaySmall: type.displaySmall!.copyWith(
        fontSize: 34,
        height: 1.08,
        fontWeight: FontWeight.w800,
        letterSpacing: -.8,
      ),
      headlineLarge: type.headlineLarge!.copyWith(
        fontSize: 32,
        height: 1.05,
        fontWeight: FontWeight.w800,
        letterSpacing: -.8,
      ),
      headlineMedium: type.headlineMedium!.copyWith(
        fontSize: 26,
        height: 1.15,
        fontWeight: FontWeight.w800,
        letterSpacing: -.5,
      ),
      titleLarge: type.titleLarge!.copyWith(
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w800,
        letterSpacing: -.3,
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
      primary: AppColors.accentEnd,
      onPrimary: AppColors.white,
      secondary: AppColors.accentStart,
      onSecondary: AppColors.white,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.fieldBorder,
      outlineVariant: AppColors.border,
      error: AppColors.danger,
    );
    const shape = StadiumBorder();
    const fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(18)),
      borderSide: BorderSide(color: AppColors.glassBorder),
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      fontFamily: fontFamily,
    );
    final type = _textTheme(base.textTheme);
    const buttonText = TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      fontWeight: FontWeight.w700,
    );
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: type,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: AppColors.ink,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -.4,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.glassSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        labelStyle: const TextStyle(color: AppColors.muted),
        hintStyle: const TextStyle(color: AppColors.muted),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          borderSide: BorderSide(color: AppColors.accentEnd, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, buttonHeight),
          backgroundColor: AppColors.accentEnd,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.glassTint,
          disabledForegroundColor: AppColors.muted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: shape,
          textStyle: buttonText,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, buttonHeight),
          backgroundColor: AppColors.accentEnd,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.glassTint,
          disabledForegroundColor: AppColors.muted,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: shape,
          textStyle: buttonText.copyWith(fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          foregroundColor: AppColors.accentEnd,
          backgroundColor: AppColors.glassSurface,
          side: const BorderSide(color: AppColors.glassBorder),
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          textStyle: buttonText.copyWith(fontSize: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: AppColors.link,
          shape: shape,
          textStyle: buttonText.copyWith(fontSize: 14),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.glassSurface,
        surfaceTintColor: Colors.transparent,
        shadowColor: Color(0x33284682),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: AppColors.glassBorder),
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.cardLarge)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.glassDivider,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.glassSurface,
        selectedColor: AppColors.glassIconBg,
        side: const BorderSide(color: AppColors.glassBorder),
        shape: const StadiumBorder(),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          color: AppColors.ink,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        checkmarkColor: AppColors.accentEnd,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(28)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: AppColors.white,
        ),
        shape: StadiumBorder(),
      ),
      timePickerTheme: const TimePickerThemeData(
        backgroundColor: AppColors.white,
        dialHandColor: AppColors.accentEnd,
        hourMinuteColor: AppColors.glassIconBg,
        hourMinuteTextColor: AppColors.accentEnd,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accentEnd,
        linearTrackColor: AppColors.glassIconBg,
      ),
    );
  }
}
