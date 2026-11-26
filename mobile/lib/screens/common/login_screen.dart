import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      AppLogo(size: 40),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'SI-MELAYUR',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(23, 28, 23, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(
                            width: 38,
                            child: Divider(color: AppColors.cyan, thickness: 3),
                          ),
                          const SizedBox(height: 19),
                          Semantics(
                            header: true,
                            child: Text(
                              'Presensi magang',
                              style: type.headlineMedium?.copyWith(
                                color: AppColors.white,
                                fontSize: 38,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Dinas Kelautan dan Perikanan\nProvinsi Jawa Timur',
                            style: type.bodyMedium?.copyWith(
                              color: AppColors.paleBlue,
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Divider(color: Color(0xFF517394)),
                          const SizedBox(height: 12),
                          Text(
                            'Magang, KP, dan PKL',
                            style: type.labelLarge?.copyWith(
                              color: AppColors.paleBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    onSignIn == null
                        ? 'Pilih tampilan demo'
                        : 'Masuk ke aplikasi',
                    style: type.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    onSignIn == null ? 'Jelajahi fitur dengan data contoh.' : 'Gunakan akun Google yang sama dengan akun di SI-MELAYUR.',
                    style: type.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 18),
                  if (onSignIn != null)
                    ElevatedButton.icon(
                      onPressed: busy ? null : onSignIn,
                      icon: const Icon(Icons.account_circle_outlined, size: 21),
                      label: const Text('Masuk dengan Google'),
                    )
                  else ...[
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
