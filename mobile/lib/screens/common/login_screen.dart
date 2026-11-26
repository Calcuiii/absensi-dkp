import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/marine_widgets.dart';
import 'access_check_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, this.onSignIn, this.busy = false, this.error});

  final VoidCallback? onSignIn;
  final bool busy;
  final String? error;

  void _openDemo(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AccessCheckScreen(role: role)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: const Alignment(0, -.52),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const BrandMasthead(),
                  const SizedBox(height: 20),
                  AspectRatio(
                    aspectRatio: 1.32,
                    child: MarinePanel(
                      child: LayoutBuilder(
                        builder: (context, constraints) => Center(
                          child: LayurIllustration(
                            size: constraints.maxHeight - 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text(
                      'Presensi magang',
                      style: type.headlineMedium?.copyWith(fontSize: 34),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Untuk peserta magang, KP, dan PKL di DKP Jawa Timur.',
                    style: type.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 24),
                  if (onSignIn != null) ...[
                    Text(
                      'Gunakan akun Google yang sama dengan akun di SI-MELAYUR.',
                      style: type.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: busy ? null : onSignIn,
                      icon: const Icon(Icons.account_circle_outlined, size: 21),
                      label: const Text('Masuk dengan Google'),
                    ),
                  ] else ...[
                    ElevatedButton(
                      onPressed: () => _openDemo(context, demoRole),
                      child: Text(
                        demoRole == UserRole.admin
                            ? 'Buka demo admin'
                            : 'Buka demo peserta',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => _openDemo(
                        context,
                        demoRole == UserRole.admin
                            ? UserRole.participant
                            : UserRole.admin,
                      ),
                      child: Text(
                        demoRole == UserRole.admin
                            ? 'Buka demo peserta'
                            : 'Buka demo admin',
                      ),
                    ),
                  ],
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
      ),
    );
  }
}
