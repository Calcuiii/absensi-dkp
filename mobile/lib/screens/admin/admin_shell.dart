import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/glass_widgets.dart';
import 'admin_profile_screen.dart';
import 'attendance_data_screen.dart';
import 'dashboard_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({
    super.key,
    required this.access,
    required this.records,
    this.date,
    required this.historyLoaded,
    required this.busy,
    this.error,
    this.notice,
    required this.onRefresh,
    required this.onLogout,
  });

  final Map<String, dynamic> access;
  final List<Map<String, dynamic>> records;
  final DateTime? date;
  final bool historyLoaded;
  final bool busy;
  final String? error;
  final String? notice;
  final Future<void> Function() onRefresh;
  final VoidCallback onLogout;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final entries = widget.records
        .map(AdminAttendanceEntry.fromRecord)
        .toList();
    final message = widget.error ?? widget.notice;
    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: [
                  AdminDashboardScreen(
                    participants: entries,
                    date: widget.date,
                    loaded: widget.historyLoaded,
                    busy: widget.busy,
                    onRefresh: widget.onRefresh,
                  ),
                  AttendanceDataScreen(
                    participants: entries,
                    date: widget.date,
                    loaded: widget.historyLoaded,
                    busy: widget.busy,
                    onRefresh: widget.onRefresh,
                  ),
                  AdminProfileScreen(
                    name:
                        '${widget.access['name'] ?? widget.access['email'] ?? 'Admin / PJ'}',
                    email: widget.access['email'] as String?,
                    busy: widget.busy,
                    onLogout: widget.onLogout,
                  ),
                ],
              ),
            ),
            if (message != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: GlassMessage(text: message, error: widget.error != null),
              ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: BottomNav(
            currentIndex: _currentIndex,
            onTap: (index) {
              if (_currentIndex == index) {
                return;
              }

              setState(() {
                _currentIndex = index;
              });
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Ringkasan',
              ),
              NavigationDestination(
                icon: Icon(Icons.fact_check_outlined),
                selectedIcon: Icon(Icons.fact_check),
                label: 'Data Presensi',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
