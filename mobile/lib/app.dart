import 'package:flutter/material.dart';

import 'screens/common/connected_home.dart';
import 'screens/common/login_screen.dart';
import 'screens/common/splash_screen.dart';
import 'services/laravel_gateway.dart';
import 'theme/app_theme.dart';

class SiMelayurApp extends StatelessWidget {
  const SiMelayurApp({super.key, this.configurationError});

  final String? configurationError;

  @override
  Widget build(BuildContext context) {
    final error =
        configurationError ??
        (AttendanceConfig.endpoint == null ||
                AttendanceConfig.googleClientId.isEmpty
            ? 'Pengelola perlu menyiapkan alamat API dan login Google sebelum aplikasi dapat digunakan.'
            : null);
    return MaterialApp(
      title: 'SI-MELAYUR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: SplashScreen(
        destination: error == null
            ? const ConnectedHome()
            : LoginScreen(error: error),
      ),
    );
  }
}
