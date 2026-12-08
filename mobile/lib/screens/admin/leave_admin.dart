import 'package:flutter/material.dart';

import '../../models/leave.dart';
import '../../services/laravel_gateway.dart' show ServiceFailure;
import '../../widgets/leave_widgets.dart';
import '../../widgets/samudra_widgets.dart' show monthShort;
import 'admin_theme.dart';
import 'admin_widgets.dart';

typedef LeaveLinkOpener = Future<bool> Function(Uri uri);

String _subtitle(LeaveRequest leave) => [
  if (leave.summary.isNotEmpty) leave.summary,
  if (leave.days > 1)
    '${leave.days} hari (${leaveRange(leave.startDate, leave.endDate, monthShort)})',
  leave.hasAttachment ? '1 lampiran' : 'tanpa lampiran',
].join(' · ');

/// Daftar izin/sakit pada tanggal terpilih di Data Presensi. Izin/sakit hanya
/// dicatat; admin cukup melihat dan menandai "dilihat".
class LeaveAdminSection extends StatefulWidget {
  const LeaveAdminSection({
    super.key,
    required this.source,
    required this.date,
    required this.openLink,
    this.onSessionEnded,
  });

  final LeaveAdminSource source;
  final DateTime date;
  final LeaveLinkOpener openLink;
  final ValueChanged<String>? onSessionEnded;

  @override
  State<LeaveAdminSection> createState() => _LeaveAdminSectionState();
}

class _LeaveAdminSectionState extends State<LeaveAdminSection> {
  LeaveDay? _day;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(LeaveAdminSection old) {
    super.didUpdateWidget(old);
    if (!DateUtils.isSameDay(old.date, widget.date)) _load();
  }

  Future<void> _load() async {
    final date = widget.date;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final day = await widget.source.adminLeave(date);
      if (mounted && DateUtils.isSameDay(date, widget.date)) {
        setState(() {
          _day = day;
          _loading = false;
        });
      }
    } catch (error) {
      if (!mounted) return;
      if (error is ServiceFailure && error.sessionEnded) {
        widget.onSessionEnded?.call(error.message);
      }
      setState(() {
        _loading = false;
        _error = error is ServiceFailure
            ? error.message
            : 'Data izin/sakit belum dapat dimuat.';
      });
    }
  }

  Future<void> _open(LeaveRequest leave) async {
    final updated = await Navigator.of(context).push<LeaveRequest>(
      MaterialPageRoute(
        builder: (_) => LeaveAdminDetailScreen(
          leave: leave,
          source: widget.source,
          openLink: widget.openLink,
          onSessionEnded: widget.onSessionEnded,
        ),
      ),
    );
    final day = _day;
    if (!mounted || updated == null || day == null) return;
    setState(
      () => _day = LeaveDay(
        date: day.date,
        requests: [
          for (final item in day.requests)
            item.id == updated.id ? updated : item,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final day = _day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminSectionTitle(
          'Izin / Sakit',
          trailing: day == null
              ? null
              : '${day.sick} sakit · ${day.permit} izin',
        ),
        const SizedBox(height: 10),
        if (_loading && day == null)
          const LinearProgressIndicator()
        else if (_error != null && day == null)
          AdminCard(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AdminColors.danger,
                      fontSize: 13,
                    ),
                  ),
                ),
                TextButton(onPressed: _load, child: const Text('Coba lagi')),
              ],
            ),
          )
        else if (day != null && day.requests.isEmpty)
          const AdminCard(
            child: Text(
              'Tidak ada izin/sakit pada tanggal ini.',
              style: TextStyle(color: AdminColors.muted, fontSize: 13),
            ),
          )
        else if (day != null)
          AdminCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, leave) in day.requests.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _LeaveRow(leave: leave, onTap: () => _open(leave)),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _LeaveRow extends StatelessWidget {
  const _LeaveRow({required this.leave, required this.onTap});

  final LeaveRequest leave;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    key: ValueKey('admin-leave-${leave.id}'),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          AdminAvatar(
            name: leave.name.isEmpty ? 'Peserta' : leave.name,
            radius: 19,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        leave.name.isEmpty ? 'Peserta' : leave.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AdminColors.navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!leave.seen) ...[
                      const SizedBox(width: 6),
                      const Tooltip(
                        message: 'Belum dilihat',
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AdminColors.ocean,
                          ),
                          child: SizedBox.square(dimension: 8),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      leave.hasAttachment
                          ? Icons.attach_file_rounded
                          : Icons.notes_rounded,
                      size: 14,
                      color: AdminColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _subtitle(leave),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AdminColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LeaveTypePill(leave.type),
        ],
      ),
    ),
  );
}

/// Detail satu izin/sakit: keterangan, pratinjau lampiran, unduh lampiran.
/// Membuka layar ini otomatis menandai pengajuan sebagai "dilihat".
class LeaveAdminDetailScreen extends StatefulWidget {
  const LeaveAdminDetailScreen({
    super.key,
    required this.leave,
    required this.source,
    required this.openLink,
    this.onSessionEnded,
  });

  final LeaveRequest leave;
  final LeaveAdminSource source;
  final LeaveLinkOpener openLink;
  final ValueChanged<String>? onSessionEnded;

  @override
  State<LeaveAdminDetailScreen> createState() => _LeaveAdminDetailScreenState();
}

class _LeaveAdminDetailScreenState extends State<LeaveAdminDetailScreen> {
  late LeaveRequest _leave = widget.leave;
  Future<LeaveAttachment>? _attachment;
  bool _downloading = false;

  @override
  void initState() {
    super.initState();
    if (_leave.hasAttachment) {
      _attachment = widget.source.leaveAttachment(_leave.id);
    }
    if (!_leave.seen) _markSeen();
  }

  void _ended(Object error) {
    if (error is ServiceFailure && error.sessionEnded) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      widget.onSessionEnded?.call(error.message);
    }
  }

  Future<void> _markSeen() async {
    try {
      await widget.source.markLeaveSeen(_leave.id);
      // Respons server tidak membawa nama; pertahankan data yang sudah ada.
      if (mounted) setState(() => _leave = _leave.markedSeen());
    } catch (error) {
      if (mounted) _ended(error);
    }
  }

  Future<void> _download() async {
    if (_downloading) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _downloading = true);
    try {
      final uri = await widget.source.leaveDownloadLink(_leave.id);
      final opened = await widget.openLink(uri);
      if (!opened) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Peramban untuk mengunduh tidak dapat dibuka.'),
          ),
        );
      }
    } catch (error) {
      if (!mounted) return;
      _ended(error);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error is ServiceFailure
                ? error.message
                : 'Lampiran belum dapat diunduh.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final leave = _leave;
    final name = leave.name.isEmpty ? 'Peserta' : leave.name;
    return Theme(
      data: adminTheme,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) Navigator.of(context).pop(_leave);
        },
        child: Scaffold(
          appBar: AppBar(title: const Text('Izin / Sakit')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              color: AdminColors.navy,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        LeaveTypePill(leave.type),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${leaveRange(leave.startDate, leave.endDate, monthShort)} ${leave.endDate.year}'
                      '${leave.days > 1 ? ' · ${leave.days} hari' : ''}',
                      style: const TextStyle(
                        color: AdminColors.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (leave.summary.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        '"${leave.summary}"',
                        style: const TextStyle(
                          color: Color(0xFF3B4A60),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _attachmentPreview(),
                    if (leave.hasAttachment) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 42,
                        child: OutlinedButton.icon(
                          key: const ValueKey('leave-download'),
                          onPressed: _downloading ? null : _download,
                          icon: _downloading
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.download_rounded, size: 18),
                          label: const Text('Unduh lampiran'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          leave.seen
                              ? Icons.done_all_rounded
                              : Icons.schedule_rounded,
                          size: 16,
                          color: leave.seen
                              ? AdminColors.success
                              : AdminColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          leave.seen ? 'Sudah dilihat' : 'Menandai dilihat…',
                          style: TextStyle(
                            color: leave.seen
                                ? AdminColors.success
                                : AdminColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Izin/sakit tercatat otomatis tanpa persetujuan. Lampiran '
                'bersifat pribadi: unduh hanya bila diperlukan.',
                style: TextStyle(
                  color: AdminColors.muted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachmentPreview() {
    final attachment = _attachment;
    Widget frame(Widget child) => Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2F8),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFDCE4EF)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
    Widget note(IconData icon, String text) => frame(
      Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AdminColors.muted, size: 30),
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AdminColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
    if (attachment == null) {
      return note(Icons.hide_image_outlined, 'Tanpa lampiran');
    }
    return FutureBuilder<LeaveAttachment>(
      future: attachment,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (snapshot.hasError) {
          return note(
            Icons.broken_image_outlined,
            'Lampiran belum dapat dimuat',
          );
        }
        if (data == null) {
          return frame(const Center(child: CircularProgressIndicator()));
        }
        if (!data.isImage) {
          return note(
            Icons.picture_as_pdf_outlined,
            'Lampiran PDF\nGunakan "Unduh lampiran" untuk membuka',
          );
        }
        return frame(
          InteractiveViewer(
            child: Image.memory(
              data.bytes,
              fit: BoxFit.contain,
              semanticLabel: 'Pratinjau lampiran',
              errorBuilder: (_, _, _) =>
                  const Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        );
      },
    );
  }
}
