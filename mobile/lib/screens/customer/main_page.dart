import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import 'cage_catalog_page.dart';
import 'home_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomePage(),
      const CageCatalogPage(),
      const _PlaceholderPage(title: 'Booking'),
      const _PlaceholderPage(title: 'Akun'),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_selectedIndex]),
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
              _buildNavigationItem(0, Icons.home_outlined, 'Beranda'),
              _buildNavigationItem(1, Icons.pets_outlined, 'Kandang'),
              _buildNavigationItem(2, Icons.calendar_today_outlined, 'Booking'),
              _buildNavigationItem(3, Icons.person_outline, 'Akun'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationItem(int index, IconData icon, String label) {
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
                  fontSize: 10,
                  color: selected ? AppTheme.deepNavy : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}
