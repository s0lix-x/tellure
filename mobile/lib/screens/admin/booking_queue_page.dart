import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';

class BookingQueuePage extends StatefulWidget {
  const BookingQueuePage({super.key});

  @override
  State<BookingQueuePage> createState() => _BookingQueuePageState();
}

class _BookingQueuePageState extends State<BookingQueuePage> {
  List<Map<String, dynamic>> _bookings = [];
  Map<int, String> _cageNames = {};
  Map<int, String> _serviceNames = {};
  int? _updatingId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final responses = await Future.wait([
        ApiService.get('/api/v1/bookings?status=pending'),
        ApiService.get('/api/v1/cages'),
        ApiService.get('/api/v1/services'),
      ]);
      for (final response in responses) {
        if (response['success'] != true) {
          throw Exception(response['message'] ?? 'Gagal memuat data booking.');
        }
      }

      final bookings = (responses[0]['data'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      final cages = <int, String>{};
      for (final item in responses[1]['data'] as List) {
        final cage = Map<String, dynamic>.from(item as Map);
        final id = int.tryParse(cage['id'].toString());
        if (id != null) cages[id] = cage['name']?.toString() ?? 'Kandang';
      }
      final services = <int, String>{};
      for (final item in responses[2]['data'] as List) {
        final service = Map<String, dynamic>.from(item as Map);
        final id = int.tryParse(service['id'].toString());
        if (id != null) services[id] = service['name']?.toString() ?? '';
      }

      if (!mounted) return;
      setState(() {
        _bookings = bookings;
        _cageNames = cages;
        _serviceNames = services;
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

  Future<void> _changeStatus(int id, String status) async {
    setState(() => _updatingId = id);
    try {
      final response = await ApiService.patch(
        '/api/v1/bookings/$id/status',
        {'status': status},
      );
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Gagal memperbarui booking.');
      }

      if (!mounted) return;
      setState(() {
        _bookings.removeWhere(
          (booking) => int.tryParse(booking['id'].toString()) == id,
        );
        _updatingId = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _updatingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: TextButton(
          onPressed: _loadBookings,
          child: Text('Gagal memuat booking. Coba lagi. $_error'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadBookings,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Antrian Booking',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${_bookings.length} MENUNGGU',
                style: const TextStyle(
                  color: AppTheme.deepNavy,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_bookings.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Tidak ada booking yang menunggu.',
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final booking in _bookings) _bookingCard(booking),
        ],
      ),
    );
  }

  Widget _bookingCard(Map<String, dynamic> booking) {
    final id = int.tryParse(booking['id'].toString());
    final cageId = int.tryParse(booking['cageId'].toString());
    final serviceId = int.tryParse(booking['serviceId']?.toString() ?? '');
    final petName = booking['petName']?.toString() ?? 'Hewan';
    final petType = _petTypeName(booking['petType']?.toString() ?? '');
    final price = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(num.tryParse(booking['totalPrice'].toString()) ?? 0);
    final busy = id != null && _updatingId == id;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFFFFF8E3),
                foregroundColor: AppTheme.deepNavy,
                child: Text(petName.isEmpty ? '?' : petName[0].toUpperCase()),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$petName ($petType)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _cageNames[cageId] ?? 'Kandang',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      '${_dateRange(booking)} · '
                      '${_serviceNames[serviceId] ?? 'Tanpa layanan'}',
                      style: const TextStyle(
                        color: AppTheme.textInactive,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                price,
                style: const TextStyle(
                  color: AppTheme.deepNavy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _actionButton(
                  'Setujui',
                  const Color(0xFF239B68),
                  id == null || _updatingId != null
                      ? null
                      : () => _changeStatus(id, 'approved'),
                  busy,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: _actionButton(
                  'Tolak',
                  const Color(0xFFDF4659),
                  id == null || _updatingId != null
                      ? null
                      : () => _changeStatus(id, 'rejected'),
                  false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    String label,
    Color color,
    VoidCallback? onPressed,
    bool loading,
  ) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(38),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: loading
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Text(label),
    );
  }

  String _petTypeName(String type) {
    const names = {
      'cat': 'Kucing',
      'dog': 'Anjing',
      'rabbit': 'Kelinci',
      'bird': 'Burung',
    };
    return names[type.toLowerCase()] ?? type;
  }

  String _dateRange(Map<String, dynamic> booking) {
    final checkIn = DateTime.tryParse(
      booking['checkInDate']?.toString() ?? '',
    );
    final checkOut = DateTime.tryParse(
      booking['checkOutDate']?.toString() ?? '',
    );
    if (checkIn == null || checkOut == null) return 'Tanggal belum tersedia';
    return '${DateFormat('dd/MM').format(checkIn)}–'
        '${DateFormat('dd/MM').format(checkOut)}';
  }
}
