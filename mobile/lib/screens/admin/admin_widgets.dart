import 'package:flutter/material.dart';

import '../../models/admin_attendance.dart';
import '../../widgets/samudra_widgets.dart' show initialsOf;
import 'admin_theme.dart';

/// Label, warna, dan ikon status presensi di layar PJ/admin.
extension AdminStatusLook on AdminStatus {
  String get label => switch (this) {
    AdminStatus.onTime => 'Tepat waktu',
    AdminStatus.late => 'Terlambat',
    AdminStatus.permission => 'Izin/Sakit',
    AdminStatus.notCheckedIn => 'Belum masuk',
  };

  /// Label ringkas di kartu Ringkasan.
  String get shortLabel => switch (this) {
    AdminStatus.onTime => 'Masuk',
    AdminStatus.late => 'Terlambat',
    AdminStatus.permission => 'Izin/Sakit',
    AdminStatus.notCheckedIn => 'Belum masuk',
  };

  Color get color => switch (this) {
    AdminStatus.onTime => AdminColors.success,
    AdminStatus.late => AdminColors.warning,
    AdminStatus.permission => AdminColors.ocean,
    AdminStatus.notCheckedIn => AdminColors.grey,
  };

  IconData get icon => switch (this) {
    AdminStatus.onTime => Icons.check_circle_outline,
    AdminStatus.late => Icons.schedule_outlined,
    AdminStatus.permission => Icons.medical_information_outlined,
    AdminStatus.notCheckedIn => Icons.remove_circle_outline,
  };
}

class AdminAvatar extends StatelessWidget {
  const AdminAvatar({super.key, required this.name, this.radius = 23});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: AdminColors.paleBlue,
    child: Text(
      initialsOf(name),
      style: TextStyle(
        color: AdminColors.ocean,
        fontSize: radius * 0.55,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

/// Chip status berwarna lembut.
class AdminChip extends StatelessWidget {
  const AdminChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.22)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class AdminSectionTitle extends StatelessWidget {
  const AdminSectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            color: AdminColors.navy,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      if (trailing != null)
        Text(
          trailing!,
          style: const TextStyle(
            color: AdminColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
    ],
  );
}

/// Kolom cari dan tombol filter status.
class AdminSearchBar extends StatelessWidget {
  const AdminSearchBar({
    super.key,
    required this.controller,
    required this.filter,
    required this.onFilter,
  });

  final TextEditingController controller;
  final AdminStatus? filter;
  final ValueChanged<AdminStatus?> onFilter;

  Future<void> _pick(BuildContext context) async {
    final picked = await showModalBottomSheet<_FilterChoice>(
      context: context,
      showDragHandle: true,
      backgroundColor: AdminColors.white,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: AdminSectionTitle('Filter status'),
            ),
            for (final choice in [null, ...AdminStatus.values])
              ListTile(
                leading: Icon(
                  choice?.icon ?? Icons.groups_outlined,
                  color: choice?.color ?? AdminColors.ocean,
                ),
                title: Text(choice?.label ?? 'Semua'),
                trailing: filter == choice
                    ? const Icon(Icons.check, color: AdminColors.ocean)
                    : null,
                onTap: () => Navigator.pop(context, _FilterChoice(choice)),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked != null) onFilter(picked.status);
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ValueListenableBuilder(
          valueListenable: controller,
          builder: (context, value, _) => TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Cari nama peserta',
              suffixIcon: value.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: controller.clear,
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Material(
        color: filter == null ? AdminColors.white : AdminColors.ocean,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AdminColors.border),
        ),
        child: IconButton(
          tooltip: 'Filter status',
          onPressed: () => _pick(context),
          icon: Icon(
            Icons.tune_rounded,
            color: filter == null ? AdminColors.navy : AdminColors.white,
          ),
          constraints: const BoxConstraints.tightFor(width: 52, height: 52),
        ),
      ),
    ],
  );
}

class _FilterChoice {
  const _FilterChoice(this.status);
  final AdminStatus? status;
}

/// Isi kosong, memuat, atau galat untuk daftar admin.
class AdminPlaceholder extends StatelessWidget {
  const AdminPlaceholder({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.error = false,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final color = error ? AdminColors.danger : AdminColors.ocean;
    return AdminCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AdminColors.navy,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AdminColors.muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Status pemuatan satu daftar presensi.
class RosterView {
  const RosterView({this.roster, this.loading = false, this.error});

  final AdminRoster? roster;
  final bool loading;
  final String? error;
}

List<AdminParticipantRow> filterRows(
  List<AdminParticipantRow> rows,
  String query,
  AdminStatus? status,
) {
  final needle = query.trim().toLowerCase();
  return rows
      .where(
        (row) =>
            (status == null || row.status == status) &&
            (needle.isEmpty || row.name.toLowerCase().contains(needle)),
      )
      .toList();
}
