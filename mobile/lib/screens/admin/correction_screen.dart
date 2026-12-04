import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/samudra_widgets.dart';

class CorrectionScreen extends StatefulWidget {
  const CorrectionScreen({super.key, required this.participant});

  final AdminParticipant participant;

  @override
  State<CorrectionScreen> createState() => _CorrectionScreenState();
}

class _CorrectionScreenState extends State<CorrectionScreen> {
  final _reason = TextEditingController();

  /// Jam baru dalam menit sejak tengah malam; null = tidak diubah.
  int? _newIn;
  int? _newOut;
  String? _formError;
  final List<String> _savedCorrections = [];

  int? get _originalIn => widget.participant.hasCheckedIn
      ? minutesOf(widget.participant.checkIn)
      : null;
  int? get _originalOut => widget.participant.hasCheckedOut
      ? minutesOf(widget.participant.checkOut)
      : null;

  int? get _effectiveIn => _newIn ?? _originalIn;
  int? get _effectiveOut => _newOut ?? _originalOut;

  bool get _changed =>
      (_newIn != null && _newIn != _originalIn) ||
      (_newOut != null && _newOut != _originalOut);

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool checkIn}) async {
    final current =
        (checkIn ? _effectiveIn : _effectiveOut) ??
        (checkIn ? kCheckInDeadline : kCheckOutTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: checkIn ? 'Jam masuk yang benar' : 'Jam pulang yang benar',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (!mounted || picked == null) return;
    final minutes = picked.hour * 60 + picked.minute;
    setState(() {
      _formError = null;
      if (checkIn) {
        _newIn = minutes == _originalIn ? null : minutes;
      } else {
        _newOut = minutes == _originalOut ? null : minutes;
      }
    });
  }

  String _statusLabel(int? checkIn) {
    if (widget.participant.status == AttendanceStatus.permission) {
      return 'Izin/Sakit';
    }
    if (checkIn == null) return 'Belum masuk';
    return checkIn <= kCheckInDeadline ? 'Tepat waktu' : 'Terlambat';
  }

  Future<void> _save() async {
    setState(() => _formError = null);
    if (!_changed) {
      setState(() => _formError = 'Ubah salah satu jam terlebih dahulu.');
      return;
    }
    final checkIn = _effectiveIn;
    final checkOut = _effectiveOut;
    if (checkIn != null && checkOut != null && checkOut < checkIn) {
      setState(
        () => _formError = 'Jam pulang tidak boleh lebih awal dari jam masuk.',
      );
      return;
    }
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _formError = 'Tulis alasan koreksi.');
      return;
    }
    final inText = checkIn == null ? '-' : formatMinutes(checkIn);
    final outText = checkOut == null ? '-' : formatMinutes(checkOut);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Simpan koreksi?'),
        content: SingleChildScrollView(
          child: Text(
            'Masuk $inText WIB\nPulang $outText WIB\n\nAlasan: $reason',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(96, 44)),
            child: const Text('Simpan simulasi'),
          ),
        ],
      ),
    );
    if (mounted && confirm == true) {
      setState(
        () => _savedCorrections.insert(
          0,
          'Masuk $inText WIB • Pulang $outText WIB\n$reason',
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Koreksi demo tersimpan di layar ini saja.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final participant = widget.participant;
    final before = _statusLabel(_originalIn);
    final after = _statusLabel(_effectiveIn);
    return Scaffold(
      body: Column(
        children: [
          SamudraHeader(
            waves: false,
            rings: const [],
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    HeaderBackButton(),
                    SizedBox(width: 12),
                    Text(
                      'Koreksi presensi',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    participant.name,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.5,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Senin, 26 Oktober 2026 · ${participant.activity} '
                  '${participant.institution}',
                  style: const TextStyle(
                    color: AppColors.headerMuted,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TimeEditor(
                        label: 'Jam masuk',
                        original: _originalIn,
                        updated: _newIn,
                        onPick: () => _pickTime(checkIn: true),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Divider(),
                      ),
                      _TimeEditor(
                        label: 'Jam pulang',
                        original: _originalOut,
                        updated: _newOut,
                        onPick: () => _pickTime(checkIn: false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Alasan koreksi',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _reason,
                  minLines: 3,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText:
                        'Contoh: GPS gagal, peserta sudah hadir pukul 07.28 '
                        '(dikonfirmasi satpam)',
                  ),
                ),
                const SizedBox(height: 14),
                _Notice(
                  text: before != after
                      ? 'Status akan berubah dari $before menjadi $after. '
                            'Catatan asli tetap tersimpan di riwayat koreksi.'
                      : 'Status tetap $before. Catatan asli tetap tersimpan '
                            'di riwayat koreksi.',
                  warning: before != after,
                ),
                if (_formError != null) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _formError!,
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _save,
                  child: const Text('Simpan koreksi'),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _savedCorrections.isEmpty
                      ? null
                      : () => _showHistory(context),
                  child: Text(
                    'Lihat riwayat koreksi (${_savedCorrections.length})',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showHistory(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            const Text(
              'Riwayat koreksi (simulasi)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            for (final item in _savedCorrections) ...[
              Text(item),
              const Divider(height: 24),
            ],
          ],
        ),
      ),
    );
  }
}

/// Satu baris jam: jam lama (dicoret jika diubah) → jam baru dari pemilih.
class _TimeEditor extends StatelessWidget {
  const _TimeEditor({
    required this.label,
    required this.original,
    required this.updated,
    required this.onPick,
  });

  final String label;
  final int? original;
  final int? updated;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final originalText = original == null ? '--.--' : formatMinutes(original!);
    final changed = updated != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        if (changed)
          Row(
            children: [
              Text(
                originalText,
                semanticsLabel: 'Sebelumnya $originalText',
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.arrow_forward_rounded, color: AppColors.muted),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  button: true,
                  label: 'Ubah $label, sekarang ${formatMinutes(updated!)}',
                  child: Material(
                    color: AppColors.paleBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppColors.cyan, width: 2),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onPick,
                      child: SizedBox(
                        height: 52,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: ExcludeSemantics(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    formatMinutes(updated!),
                                    style: const TextStyle(
                                      color: AppColors.navy,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.schedule_rounded,
                                  color: AppColors.navy,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        else
          Row(
            children: [
              Text(
                originalText,
                style: TextStyle(
                  color: original == null ? AppColors.faint : AppColors.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'tidak diubah',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ),
              OutlinedButton(
                onPressed: onPick,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(64, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text('Ubah', semanticsLabel: 'Ubah $label'),
              ),
            ],
          ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.warning});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: warning ? const Color(0xFFFFFBEB) : AppColors.paleBlue,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            warning ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            size: 20,
            color: warning ? const Color(0xFF78350F) : AppColors.link,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: warning ? const Color(0xFF78350F) : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
