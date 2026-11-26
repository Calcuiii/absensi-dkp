import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/desk_widgets.dart';

class CorrectionScreen extends StatefulWidget {
  const CorrectionScreen({super.key, required this.participant});

  final AdminParticipant participant;

  @override
  State<CorrectionScreen> createState() => _CorrectionScreenState();
}

class _CorrectionScreenState extends State<CorrectionScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _inTime;
  late final TextEditingController _outTime;
  final _reason = TextEditingController();
  String? _formError;
  String? _simulatedResult;

  String get _originalIn =>
      widget.participant.hasCheckedIn ? widget.participant.checkIn : '';
  String get _originalOut =>
      widget.participant.hasCheckedOut ? widget.participant.checkOut : '';

  @override
  void initState() {
    super.initState();
    _inTime = TextEditingController(text: _originalIn);
    _outTime = TextEditingController(text: _originalOut);
  }

  @override
  void dispose() {
    _inTime.dispose();
    _outTime.dispose();
    _reason.dispose();
    super.dispose();
  }

  String? _validateTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Masukkan jam.';
    if (!RegExp(r'^(?:[01]\d|2[0-3])[.:][0-5]\d$').hasMatch(raw.trim())) {
      return 'Gunakan format 07.30.';
    }
    return null;
  }

  Future<void> _review() async {
    setState(() => _formError = null);
    if (!_form.currentState!.validate()) return;
    final checkIn = _inTime.text.trim().replaceAll(':', '.');
    final checkOut = _outTime.text.trim().replaceAll(':', '.');
    if (checkOut.compareTo(checkIn) < 0) {
      setState(
        () => _formError = 'Jam pulang tidak boleh lebih awal dari jam masuk.',
      );
      return;
    }
    if (checkIn == _originalIn && checkOut == _originalOut) {
      setState(
        () => _formError = 'Ubah salah satu jam untuk melihat ringkasan.',
      );
      return;
    }
    final reason = _reason.text.trim();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tinjau koreksi'),
        content: SingleChildScrollView(
          child: Text(
            'Masuk $checkIn WIB\nPulang $checkOut WIB\n\nAlasan: $reason',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan simulasi'),
          ),
        ],
      ),
    );
    if (mounted && confirm == true) {
      setState(
        () => _simulatedResult =
            'Masuk $checkIn WIB • Pulang $checkOut WIB\n$reason',
      );
    }
  }

  @override
  Widget build(BuildContext context) => PageShell(
    title: 'Koreksi presensi',
    showBack: true,
    child: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 30),
        children: [
          DeskHeading(
            title: widget.participant.name,
            detail: '26 Oktober 2026',
          ),
          const SizedBox(height: 18),
          AttendanceJournal(
            date: 'Catatan sebelum koreksi',
            checkIn: _originalIn.isEmpty ? null : _originalIn,
            checkOut: _originalOut.isEmpty ? null : _originalOut,
            showCompletion: false,
          ),
          const SizedBox(height: 21),
          const SectionTitle(title: 'Jam yang benar'),
          const SizedBox(height: 10),
          TextFormField(
            controller: _inTime,
            keyboardType: TextInputType.datetime,
            textInputAction: TextInputAction.next,
            validator: _validateTime,
            decoration: const InputDecoration(
              labelText: 'Jam masuk',
              hintText: '07.30',
              suffixText: 'WIB',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _outTime,
            keyboardType: TextInputType.datetime,
            textInputAction: TextInputAction.next,
            validator: _validateTime,
            decoration: const InputDecoration(
              labelText: 'Jam pulang',
              hintText: '15.30',
              suffixText: 'WIB',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _reason,
            minLines: 2,
            maxLines: 4,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Tulis alasan koreksi.'
                : null,
            decoration: const InputDecoration(
              labelText: 'Alasan koreksi',
              alignLabelWithHint: true,
            ),
          ),
          if (_formError != null) ...[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                _formError!,
                style: const TextStyle(color: AppColors.danger),
              ),
            ),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _review,
            child: const Text('Tinjau koreksi'),
          ),
          const SizedBox(height: 12),
          const Text(
            'Koreksi demo hanya berlaku di layar ini.',
            style: TextStyle(color: AppColors.muted),
          ),
          if (_simulatedResult != null) ...[
            const SizedBox(height: 18),
            const SectionTitle(title: 'Simulasi koreksi terakhir'),
            const SizedBox(height: 10),
            InfoCard(
              child: Semantics(
                liveRegion: true,
                child: Text(_simulatedResult!),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
