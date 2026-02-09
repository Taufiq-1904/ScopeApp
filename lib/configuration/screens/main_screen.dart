import 'package:flutter/material.dart';
import 'dashboard_screen.dart';
import 'devices_screen.dart';
import 'alerts_screen.dart';
import '../models/auth.dart';

class MainScreen extends StatefulWidget {
  final String? username;
  final UserRole role;

  const MainScreen({Key? key, this.username, required this.role})
      : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = _buildScreens();
  }

  List<Widget> _buildScreens() {
    final dashboard = DashboardScreen(username: widget.username ?? 'User');
    if (widget.role == UserRole.viewer) {
      return [dashboard];
    }
    return [
      dashboard,
      const DevicesScreen(),
      AlertsScreen(role: widget.role),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isViewer = widget.role == UserRole.viewer;

    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: isViewer
          ? null
          : BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              selectedItemColor: Theme.of(context).primaryColor,
              unselectedItemColor: Colors.grey,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_outlined),
                  activeIcon: Icon(Icons.dashboard),
                  label: 'Dashboard',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.devices_outlined),
                  activeIcon: Icon(Icons.devices),
                  label: 'Devices',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.notifications_outlined),
                  activeIcon: Icon(Icons.notifications),
                  label: 'Alerts',
                ),
              ],
            ),
    );
  }
}
