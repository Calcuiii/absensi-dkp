import 'package:flutter/material.dart';

import '../../widgets/common_widgets.dart';
import 'admin_profile_screen.dart';
import 'attendance_data_screen.dart';
import 'dashboard_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, this.onLogout, this.connected = false});

  /// Dipanggil saat admin menekan Keluar (mode tersambung).
  final VoidCallback? onLogout;

  /// true bila dibuka setelah login Firebase. Layar Ringkasan/Data Presensi
  /// belum tersambung ke server, jadi diberi penanda data contoh.
  final bool connected;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _currentIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();

    _pages = [
      const AdminDashboardScreen(),
      const AttendanceDataScreen(),
      AdminProfileScreen(onLogout: widget.onLogout),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          if (widget.connected) const _SampleDataBanner(),
          Expanded(child: IndexedStack(index: _currentIndex, children: _pages)),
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
    );
  }
}

/// Penanda sementara: tampilan admin tersambung masih memakai data contoh
/// sampai layar dihubungkan ke fungsi server (getAdminSummary, dst.).
class _SampleDataBanner extends StatelessWidget {
  const _SampleDataBanner();

  @override
  Widget build(BuildContext context) {
    return const Material(
      color: Color(0xFFFFE6A6),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: EdgeInsets.all(6),
            child: Text(
              'DATA CONTOH • BELUM TERSAMBUNG KE SERVER',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.black87),
            ),
          ),
        ),
      ),
    );
  }
}
