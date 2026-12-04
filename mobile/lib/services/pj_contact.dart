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

/// Kontak PJ umum DKP Jatim untuk bantuan sebelum masuk (nomor dari pemilik
/// proyek). Ganti di sini saja bila nomornya berubah.
const kGeneralPjPhone = '6285253000485';
const kGeneralPjPhoneLabel = '+62 852-5300-0485';

/// Tautan WhatsApp ke PJ umum untuk peserta yang belum bisa masuk.
Uri loginHelpUri() => pjChatUri(
  phone: kGeneralPjPhone,
  message:
      'Halo, saya peserta magang DKP Jatim dan belum bisa masuk ke '
      'SI-MELAYUR.',
);

/// Membuka WhatsApp ke PJ umum; jika gagal, tampilkan nomornya.
Future<void> openLoginHelp(BuildContext context) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  var opened = false;
  try {
    opened = await launchUrl(
      loginHelpUri(),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    messenger?.showSnackBar(
      const SnackBar(
        content: Text(
          'WhatsApp tidak dapat dibuka. Hubungi PJ di $kGeneralPjPhoneLabel.',
        ),
      ),
    );
  }
}
