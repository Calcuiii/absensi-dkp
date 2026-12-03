import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/samudra_widgets.dart';
import '../common/login_screen.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  static const _name = 'Budi Santoso, S.Pi';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SamudraHeader(
            rings: const [80],
            ringOffset: Offset(MediaQuery.sizeOf(context).width / 2, 70),
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 26),
            child: Center(
              child: Column(
                children: [
                  const InitialsAvatar(
                    name: _name,
                    size: 84,
                    radius: 28,
                    background: AppColors.cyanLight,
                  ),
                  const SizedBox(height: 14),
                  Semantics(
                    header: true,
                    child: const Text(
                      _name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'budi.santoso@dkp.jatimprov.go.id',
                    style: TextStyle(
                      color: AppColors.headerMuted,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.headerSurface,
                      border: Border.all(color: AppColors.headerLine),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Admin / PJ',
                      style: TextStyle(
                        color: AppColors.cyanLight,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SurfaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      _infoRow('Peran', 'Admin / PJ'),
                      const Divider(),
                      _infoRow('Instansi', 'DKP Provinsi Jawa Timur'),
                      const Divider(),
                      _infoRow('Lokasi', 'Surabaya'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const DemoNote(
                  text:
                      'Akun Admin/PJ tidak dibatasi oleh periode magang peserta. '
                      'Kewenangan akun mengikuti data yang diberikan oleh sistem.',
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(
                          builder: (_) => const LoginScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                      backgroundColor: AppColors.white,
                    ),
                    child: const Text('Keluar / Ganti Akun'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 14),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}
