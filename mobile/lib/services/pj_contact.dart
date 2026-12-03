import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Nomor pengganti selama data PJ belum memuat nomor WhatsApp.
/// Ganti dengan nomor asli dari SI-MELAYUR saat data tersedia.
const kPlaceholderPjPhone = '6280000000000';

/// Menyusun tautan wa.me; nomor dibersihkan dari spasi, tanda +, dan 0 awal.
Uri pjChatUri({required String phone, required String message}) {
  var digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('0')) digits = '62${digits.substring(1)}';
  if (digits.isEmpty) digits = kPlaceholderPjPhone;
  return Uri.https('wa.me', '/$digits', {'text': message});
}

/// Membuka WhatsApp untuk mengabari PJ. Menampilkan pesan jika gagal.
Future<void> openPjChat(
  BuildContext context, {
  required String supervisor,
  required String participantName,
  String phone = '',
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final uri = pjChatUri(
    phone: phone,
    message:
        'Halo $supervisor, saya $participantName. '
        'Saya ingin menyampaikan izin/sakit hari ini.',
  );
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    messenger?.showSnackBar(
      const SnackBar(
        content: Text('WhatsApp tidak dapat dibuka di perangkat ini.'),
      ),
    );
  }
}
