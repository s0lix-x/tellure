import 'package:flutter/material.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';
import '../auth/login_page.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  Map<String, dynamic>? _profile;
  int _bookingCount = 0;
  int _petCount = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final responses = await Future.wait([
        ApiService.get('/api/v1/users/me'),
        ApiService.get('/api/v1/bookings'),
      ]);
      if (responses[0]['success'] != true) {
        throw Exception(responses[0]['message'] ?? 'Gagal memuat profil.');
      }
      if (responses[1]['success'] != true) {
        throw Exception(responses[1]['message'] ?? 'Gagal memuat booking.');
      }

      final profile = Map<String, dynamic>.from(responses[0]['data'] as Map);
      final bookings = (responses[1]['data'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      final petNames = bookings
          .map((booking) => booking['petName']?.toString().trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toSet();

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _bookingCount = bookings.length;
        _petCount = petNames.length;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    try {
      await ApiService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginPage()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal keluar: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            TextButton(onPressed: _loadAccount, child: const Text('Coba lagi')),
          ],
        ),
      );
    }

    final username = _profile?['username']?.toString() ?? 'Pengguna';
    final email = _profile?['email']?.toString() ?? '';
    final phone = _profile?['phoneNumber']?.toString() ?? '';

    return RefreshIndicator(
      onRefresh: _loadAccount,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          Text(
            'Akun',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _cardDecoration(),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFFFFF3DB),
                  child: Text(
                    username.isEmpty ? 'U' : username[0].toUpperCase(),
                    style: const TextStyle(
                      color: AppTheme.deepNavy,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      if (email.isNotEmpty)
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppTheme.textInactive,
                            fontSize: 12,
                          ),
                        ),
                      if (phone.isNotEmpty)
                        Text(
                          phone,
                          style: const TextStyle(
                            color: AppTheme.textInactive,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _statCard(
                  'Total Booking',
                  _bookingCount,
                  const Color(0xFFFFF3DB),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: _statCard('Anabul', _petCount, Colors.white)),
            ],
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: _logout,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFE34D59),
              side: const BorderSide(color: Color(0xFFFFCDD2)),
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, int value, Color color) => Container(
    height: 82,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.borderLight),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 12)),
        const Spacer(),
        Text(
          '$value',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppTheme.borderLight),
  );
}
