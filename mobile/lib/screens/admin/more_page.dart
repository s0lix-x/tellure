import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';
import '../auth/login_page.dart';

class AdminMorePage extends StatefulWidget {
  const AdminMorePage({super.key});

  @override
  State<AdminMorePage> createState() => _AdminMorePageState();
}

class _AdminMorePageState extends State<AdminMorePage> {
  Map<String, dynamic> _profile = {};
  List<Map<String, dynamic>> _services = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final responses = await Future.wait([
        ApiService.get('/api/v1/users/me'),
        ApiService.get('/api/v1/services'),
      ]);
      for (final response in responses) {
        if (response['success'] != true) {
          throw Exception(response['message'] ?? 'Gagal memuat data.');
        }
      }

      final profile = Map<String, dynamic>.from(responses[0]['data'] as Map);
      final services = (responses[1]['data'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _services = services;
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

  Future<void> _addService() async {
    final formKey = GlobalKey<FormState>();
    var serviceName = '';
    var servicePrice = '';

    final data = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Tambah Layanan',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    textCapitalization: TextCapitalization.words,
                    onChanged: (value) => serviceName = value,
                    decoration: const InputDecoration(
                      labelText: 'Nama Layanan',
                      fillColor: AppTheme.warmCloud,
                    ),
                    validator: (value) =>
                        value == null || value.trim().length < 3
                        ? 'Nama minimal 3 karakter.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    keyboardType: TextInputType.number,
                    onChanged: (value) => servicePrice = value,
                    decoration: const InputDecoration(
                      labelText: 'Harga',
                      prefixText: 'Rp  ',
                      fillColor: AppTheme.warmCloud,
                    ),
                    validator: (value) => (int.tryParse(value ?? '') ?? 0) <= 0
                        ? 'Masukkan harga yang valid.'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      if (!formKey.currentState!.validate()) return;
                      Navigator.pop(sheetContext, {
                        'name': serviceName.trim(),
                        'price': int.parse(servicePrice),
                      });
                    },
                    child: const Text('Simpan Layanan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (data == null) return;

    try {
      final response = await ApiService.post('/api/v1/services', data);
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Gagal menambah layanan.');
      }
      _loadData();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _deleteService(Map<String, dynamic> service) async {
    final id = int.tryParse(service['id']?.toString() ?? '');
    if (id == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ID layanan tidak valid.')));
      return;
    }

    final name = service['name']?.toString() ?? 'Layanan';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus layanan?'),
        content: Text('Hapus layanan "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final response = await ApiService.delete('/api/v1/services/$id');
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Gagal menghapus layanan.');
      }
      if (!mounted) return;
      setState(() {
        _services.removeWhere(
          (item) => int.tryParse(item['id']?.toString() ?? '') == id,
        );
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: TextButton(
          onPressed: _loadData,
          child: Text('Gagal memuat data. Coba lagi. $_error'),
        ),
      );
    }

    final username = _profile['username']?.toString() ?? 'Admin';
    final initial = username.isEmpty ? 'A' : username[0].toUpperCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFFFF1C2),
                foregroundColor: AppTheme.deepNavy,
                child: Text(initial),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    username,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Text(
                    'Admin',
                    style: TextStyle(
                      color: AppTheme.textInactive,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Layanan Tambahan',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            TextButton(onPressed: _addService, child: const Text('+ Tambah')),
          ],
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: _services.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text('Belum ada layanan tambahan.'),
                )
              : Column(
                  children: [
                    for (var index = 0; index < _services.length; index++) ...[
                      if (index > 0)
                        const Divider(height: 1, color: AppTheme.borderLight),
                      _serviceRow(_services[index]),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          height: 46,
          child: OutlinedButton(
            onPressed: _logout,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFE34D59),
              side: const BorderSide(color: Color(0xFFE34D59)),
            ),
            child: const Text('Keluar'),
          ),
        ),
      ],
    );
  }

  Widget _serviceRow(Map<String, dynamic> service) {
    final price = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(num.tryParse(service['price'].toString()) ?? 0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      child: Row(
        children: [
          Expanded(child: Text(service['name']?.toString() ?? 'Layanan')),
          Text(price, style: const TextStyle(fontWeight: FontWeight.w600)),
          IconButton(
            onPressed: () => _deleteService(service),
            icon: const Icon(Icons.delete_outline, color: Color(0xFFE34D59)),
            tooltip: 'Hapus layanan',
          ),
        ],
      ),
    );
  }
}
