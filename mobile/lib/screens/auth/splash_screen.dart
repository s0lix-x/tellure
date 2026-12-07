import 'package:flutter/material.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';
import '../admin/admin_main_page.dart';
import '../customer/main_page.dart';
import 'login_page.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late Future<String?> _role;

  @override
  void initState() {
    super.initState();
    _role = _loadRole();
  }

  Future<String?> _loadRole() async {
    final token = await ApiService.getToken();
    await Future.delayed(const Duration(seconds: 1));
    if (token == null || token.isEmpty) return null;

    final response = await ApiService.get('/api/v1/users/me');
    if (response['success'] != true) {
      throw Exception(response['message'] ?? 'Gagal memuat profil.');
    }

    final profile = response['data'];
    if (profile is! Map) {
      throw const FormatException('Data profil tidak valid.');
    }
    return profile['role']?.toString() ?? 'customer';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _role,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(snapshot.error.toString()),
                  TextButton(
                    onPressed: () => setState(() => _role = _loadRole()),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.data == null) return const LoginPage();
          return snapshot.data == 'admin'
              ? const AdminMainPage()
              : const MainPage();
        }

        return Scaffold(
          key: const ValueKey('splash-screen'),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/logotellure.png', width: 80, height: 80),
                const SizedBox(height: 12),
                Text(
                  'tellure',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.deepNavy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
