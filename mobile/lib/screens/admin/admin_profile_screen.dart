import 'package:flutter/material.dart';

import '../../widgets/samudra_widgets.dart';

import 'admin_theme.dart';
import '../common/login_screen.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({
    super.key,
    this.name = 'Admin / PJ',
    this.email,
    this.busy = false,
    this.onLogout,
  });

  final String name;
  final String? email;
  final bool busy;

  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil'), centerTitle: false),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _buildProfileHeader(),
            const SizedBox(height: 24),

            _buildInformationCard(),
            const SizedBox(height: 24),

            _buildLogoutButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: AdminColors.paleBlue,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Center(
            child: Text(
              initialsOf(name),
              style: const TextStyle(
                color: AdminColors.ocean,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AdminColors.navy,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        if (email != null)
          Text(
            email!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AdminColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
      ],
    );
  }

  Widget _buildInformationCard() {
    return AdminCard(
      child: Column(
        children: [
          _buildInfoRow(
            icon: Icons.badge_outlined,
            label: 'Peran',
            value: 'Admin / PJ',
          ),
          const Divider(height: 24),
          _buildInfoRow(
            icon: Icons.account_balance_outlined,
            label: 'Instansi',
            value: 'DKP Provinsi Jawa Timur',
          ),
          const Divider(height: 24),
          _buildInfoRow(
            icon: Icons.location_on_outlined,
            label: 'Lokasi',
            value: 'Surabaya',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AdminColors.paleBlue,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: AdminColors.ocean),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AdminColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: AdminColors.navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: busy
            ? null
            : onLogout ??
                  () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginScreen(),
                      ),
                      (route) => false,
                    );
                  },
        icon: const Icon(Icons.logout_outlined),
        label: const Text('Keluar / Ganti Akun'),
        style: OutlinedButton.styleFrom(
          backgroundColor: AdminColors.ocean,
          foregroundColor: AdminColors.white,
          side: const BorderSide(color: AdminColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
