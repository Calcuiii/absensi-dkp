import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/marine_widgets.dart';
import '../../widgets/samudra_widgets.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.onSignIn, this.busy = false, this.error});

  final VoidCallback? onSignIn;
  final bool busy;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SamudraHeader(
            waves: true,
            rings: const [90, 60],
            ringOffset: const Offset(50, 40),
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    AppLogo(size: 40),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SI-MELAYUR',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'DKP Jawa Timur',
                            style: TextStyle(
                              color: AppColors.headerMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Center(
                  child: LayurIllustration(
                    size: (width * .5).clamp(150.0, 200.0),
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Presensi magang',
                        style: type.headlineMedium?.copyWith(
                          fontSize: 32,
                          letterSpacing: -1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Untuk peserta magang, KP, dan PKL di DKP Jawa Timur.',
                      style: type.bodyMedium?.copyWith(
                        color: AppColors.muted,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Gunakan akun Google yang sama dengan akun di SI-MELAYUR.',
                      style: type.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: busy ? null : onSignIn,
                      icon: const Icon(Icons.account_circle_outlined, size: 22),
                      label: const Text('Masuk dengan Google'),
                    ),
                    if (busy) ...[
                      const SizedBox(height: 14),
                      const LinearProgressIndicator(
                        semanticsLabel: 'Memeriksa akses',
                      ),
                      const SizedBox(height: 8),
                      const Text('Memeriksa akses akun…'),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 14),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          error!,
                          style: type.bodyMedium?.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
