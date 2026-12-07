import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import 'booking_queue_page.dart';
import 'cage_management_page.dart';
import 'dashboard_page.dart';
import 'more_page.dart';

class AdminMainPage extends StatefulWidget {
  const AdminMainPage({super.key});

  @override
  State<AdminMainPage> createState() => _AdminMainPageState();
}

class _AdminMainPageState extends State<AdminMainPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: const [
            DashboardPage(),
            BookingQueuePage(),
            CageManagementPage(),
            AdminMorePage(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: AppTheme.deepNavy,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: [
              _navigationItem(0, Icons.dashboard_outlined, 'Dashboard'),
              _navigationItem(1, Icons.calendar_today_outlined, 'Booking'),
              _navigationItem(2, Icons.pets_outlined, 'Kandang'),
              _navigationItem(3, Icons.more_horiz, 'Lainnya'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navigationItem(int index, IconData icon, String label) {
    final selected = _selectedIndex == index;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => setState(() => _selectedIndex = index),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF5D565) : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? AppTheme.deepNavy : Colors.white,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppTheme.deepNavy : Colors.white,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
