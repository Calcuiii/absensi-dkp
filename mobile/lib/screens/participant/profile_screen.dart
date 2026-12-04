import 'package:flutter/material.dart';

import '../../data/demo_data.dart';
import '../../services/pj_contact.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/samudra_widgets.dart';
import '../common/login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _logout(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = nowWib();
    final total = participantEnd.difference(participantStart).inDays + 1;
    final day =
        (DateTime(
                  today.year,
                  today.month,
                  today.day,
                ).difference(participantStart).inDays +
                1)
            .clamp(0, total);
    final percent = (day / total * 100).round();
    String short(DateTime date) =>
        '${date.day} ${monthShort(date.month)} ${date.year}';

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
                  InitialsAvatar(
                    name: participant.name,
                    size: 84,
                    radius: 28,
                    background: AppColors.cyanLight,
                  ),
                  const SizedBox(height: 14),
                  Semantics(
                    header: true,
                    child: Text(
                      participant.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    participant.email,
                    style: const TextStyle(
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
                      color: const Color(0xFF065F46),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Peserta aktif · ${participant.activity}',
                      style: const TextStyle(
                        color: AppColors.successBg,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ValueRow(
                        label: 'Periode magang',
                        value: '$percent%',
                        valueColor: AppColors.muted,
                        bold: false,
                      ),
                      const SizedBox(height: 10),
                      ProgressBar(
                        value: day / total,
                        color: AppColors.cyan,
                        semanticsLabel: 'Periode berjalan $percent persen',
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            short(participantStart),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            short(participantEnd),
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SurfaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      _infoRow('Instansi asal', participant.institution),
                      const Divider(),
                      _infoRow('Jenis kegiatan', participant.activity),
                      const Divider(),
                      _infoRow('Penempatan', 'DKP Jatim, Surabaya'),
                      const Divider(),
                      _supervisorRow(context),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const DemoNote(
                  text:
                      'Data utama bersumber dari SI-MELAYUR. Peserta tidak dapat '
                      'mengubah data ini dari aplikasi.',
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => _showLogoutConfirmation(context),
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
      crossAxisAlignment: CrossAxisAlignment.start,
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

  Widget _supervisorRow(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        const Text(
          'PJ',
          style: TextStyle(color: AppColors.muted, fontSize: 14),
        ),
        const Spacer(),
        TextButton.icon(
          onPressed: () => openPjChat(
            context,
            supervisor: participant.supervisor,
            participantName: participant.name,
            phone: participant.supervisorPhone,
          ),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.whatsapp,
            padding: const EdgeInsets.only(left: 8),
          ),
          iconAlignment: IconAlignment.end,
          icon: const Icon(Icons.chat_outlined, size: 16),
          label: Text(
            participant.supervisor,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );

  void _showLogoutConfirmation(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Keluar dari akun?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Anda akan kembali ke halaman masuk SI-MELAYUR. '
            'Untuk menggunakan akun lain, silakan masuk kembali.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _logout(context);
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(96, 44),
                backgroundColor: AppColors.danger,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}
