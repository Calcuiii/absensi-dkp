import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';
import '../admin/admin_shell.dart';
import '../participant/participant_shell.dart';

class AccessCheckScreen extends StatefulWidget {
  const AccessCheckScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<AccessCheckScreen> createState() => _AccessCheckScreenState();
}

class _AccessCheckScreenState extends State<AccessCheckScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      final Widget destination = widget.role == UserRole.admin
          ? const AdminShell()
          : const ParticipantShell();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => destination),
        (route) => false,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageShell(
    title: 'Akses demo',
    showBack: true,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 28),
      children: [
        DeskHeading(
          title: 'Menyiapkan akun contoh',
          detail: widget.role == UserRole.admin
              ? 'Memuat tampilan Admin/PJ.'
              : 'Memuat tampilan peserta.',
        ),
        const SizedBox(height: 24),
        const LinearProgressIndicator(semanticsLabel: 'Menyiapkan demo'),
      ],
    ),
  );
}
