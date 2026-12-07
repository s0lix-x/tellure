import 'package:flutter/material.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';
import '../customer/main_page.dart';
import 'login_page.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final Future<String?> _token;

  @override
  void initState() {
    super.initState();
    _token = _loadToken();
  }

  Future<String?> _loadToken() async {
    final token = ApiService.getToken();
    await Future.delayed(const Duration(seconds: 1));
    return token;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _token,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(body: Center(child: Text(snapshot.error.toString())));
        }

        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.data != null && snapshot.data!.isNotEmpty) {
            return const MainPage();
          }
          return const LoginPage();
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
