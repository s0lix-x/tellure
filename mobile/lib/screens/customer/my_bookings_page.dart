import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';
import 'booking_detail_page.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  static const _filterLabels = ['Semua', 'Menunggu', 'Disetujui', 'Selesai'];
  static const _filterStatuses = [null, 'pending', 'approved', 'completed'];

  List<Map<String, dynamic>> _bookings = [];
  Map<int, String> _cageNames = {};
  int _selectedFilter = 0;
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
      final bookingResponse = await ApiService.get('/api/v1/bookings');
      final cageResponse = await ApiService.get('/api/v1/cages');
      if (bookingResponse['success'] != true) {
        throw Exception(bookingResponse['message'] ?? 'Gagal memuat booking.');
      }
      if (cageResponse['success'] != true) {
        throw Exception(cageResponse['message'] ?? 'Gagal memuat kandang.');
      }

      final bookings = (bookingResponse['data'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      final cageNames = <int, String>{};
      for (final item in cageResponse['data'] as List) {
        final cage = Map<String, dynamic>.from(item as Map);
        final id = int.tryParse(cage['id'].toString());
        if (id != null) cageNames[id] = cage['name']?.toString() ?? 'Kandang';
      }

      if (!mounted) return;
      setState(() {
        _bookings = bookings;
        _cageNames = cageNames;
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

  List<Map<String, dynamic>> get _filteredBookings {
    final status = _filterStatuses[_selectedFilter];
    if (status == null) return _bookings;
    return _bookings.where((booking) => booking['status'] == status).toList();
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
            TextButton(
              onPressed: _loadBookings,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadBookings,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text(
            'Booking Saya',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < _filterLabels.length; index++) ...[
                  if (index > 0) const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(_filterLabels[index]),
                    selected: _selectedFilter == index,
                    onSelected: (_) => setState(() => _selectedFilter = index),
                    selectedColor: AppTheme.deepNavy,
                    backgroundColor: const Color(0xFFEEF0F8),
                    labelStyle: TextStyle(
                      color: _selectedFilter == index
                          ? Colors.white
                          : AppTheme.deepNavy,
                    ),
                    showCheckmark: false,
                    side: BorderSide.none,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (_filteredBookings.isEmpty)
            SizedBox(
              height: 240,
              child: Center(
                child: Text(
                  _bookings.isEmpty
                      ? 'Belum ada booking.'
                      : 'Tidak ada booking di status ini.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textInactive,
                  ),
                ),
              ),
            )
          else
            for (final booking in _filteredBookings) _bookingCard(booking),
        ],
      ),
    );
  }

  Widget _bookingCard(Map<String, dynamic> booking) {
    final cageId = int.tryParse(booking['cageId'].toString());
    final cageName = _cageNames[cageId] ?? 'Kandang';
    final status = booking['status']?.toString() ?? '';
    final petName = booking['petName']?.toString() ?? 'Hewan';
    final note = booking['petDescription']?.toString() ?? '';

    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(top: 8),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BookingDetailPage(
              bookingId: int.parse(booking['id'].toString()),
              cageName: cageName,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$petName – $cageName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppTheme.deepNavy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _statusBadge(status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Kandang ${cageId ?? '-'}  •  ${_formatDateRange(booking)}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppTheme.textInactive),
              ),
              if (note.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Catatan: $note',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppTheme.textInactive),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    var label = 'Menunggu';
    var color = const Color(0xFFB87916);
    var background = const Color(0xFFFFF3DB);
    switch (status) {
      case 'approved':
        label = 'Disetujui';
        color = const Color(0xFF16845B);
        background = const Color(0xFFE7F6EF);
        break;
      case 'completed':
        label = 'Selesai';
        color = const Color(0xFF596174);
        background = const Color(0xFFEEF0F5);
        break;
      case 'rejected':
        label = 'Ditolak';
        color = const Color(0xFFE34D59);
        background = const Color(0xFFFFEEF0);
        break;
      case 'cancelled':
        label = 'Dibatalkan';
        color = const Color(0xFF777E8E);
        background = const Color(0xFFF0F1F4);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _formatDateRange(Map<String, dynamic> booking) {
    final checkIn = DateTime.tryParse(booking['checkInDate']?.toString() ?? '');
    final checkOut = DateTime.tryParse(
      booking['checkOutDate']?.toString() ?? '',
    );
    if (checkIn == null || checkOut == null) return 'Tanggal belum tersedia';
    return '${DateFormat('dd/MM').format(checkIn)} – '
        '${DateFormat('dd/MM').format(checkOut)}';
  }
}
