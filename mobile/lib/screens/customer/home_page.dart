import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';
import 'booking_detail_page.dart';
import 'cage_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.onBookingSuccess});

  final VoidCallback? onBookingSuccess;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _loading = true;
  String? _error;
  String? _username;
  Map<String, dynamic>? _booking;
  Map<String, dynamic>? _latestUpdate;
  List<Map<String, dynamic>> _cages = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final response = await ApiService.get('/api/v1/cages');
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Gagal memuat kandang.');
      }

      final cages = response['data'] as List;
      _cages = cages
          .map((item) => Map<String, dynamic>.from(item as Map))
          .where((cage) => cage['isAvailable'] == true)
          .toList();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
      return;
    }

    try {
      final token = await ApiService.getToken();
      if (token != null && token.isNotEmpty) {
        final userResponse = await ApiService.get('/api/v1/users/me');
        if (userResponse['success'] != true) {
          throw Exception(userResponse['message'] ?? 'Gagal memuat profil.');
        }
        _username = userResponse['data']['username']?.toString();

        final bookingResponse = await ApiService.get('/api/v1/bookings');
        if (bookingResponse['success'] != true) {
          throw Exception(
            bookingResponse['message'] ?? 'Gagal memuat booking.',
          );
        }

        final bookings = bookingResponse['data'] as List;
        if (bookings.isNotEmpty) {
          _booking = Map<String, dynamic>.from(bookings.first as Map);
        }

        if (_booking != null) {
          final updateResponse = await ApiService.get(
            '/api/v1/care-updates?bookingId=${_booking!['id']}',
          );
          if (updateResponse['success'] != true) {
            throw Exception(
              updateResponse['message'] ?? 'Gagal memuat jurnal.',
            );
          }

          final updates = updateResponse['data'] as List;
          if (updates.isNotEmpty) {
            _latestUpdate = Map<String, dynamic>.from(updates.first as Map);
          }
        }
      }
    } catch (error) {
      _error = error.toString();
    }

    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset('assets/logotellure.png', width: 30, height: 30),
              const SizedBox(width: 8),
              Text(
                'tellure',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (_username != null) ...[
            const SizedBox(height: 16),
            Text(
              'Halo, $_username 👋',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
            TextButton(
              onPressed: () {
                setState(() {
                  _loading = true;
                  _error = null;
                });
                _loadData();
              },
              child: const Text('Coba lagi'),
            ),
          ],
          if (_booking != null) ...[
            const SizedBox(height: 20),
            _buildBookingCard(context),
          ],
          if (_cages.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'Kandang tersedia',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 218,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _cages.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) =>
                    _buildCageCard(context, _cages[index]),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBookingCard(BuildContext context) {
    final booking = _booking!;
    final cage = _cages.where((item) => item['id'] == booking['cageId']);
    final cageName = cage.isEmpty ? 'Kandang' : cage.first['name'].toString();
    final bookingStatus = booking['status']?.toString() ?? 'pending';
    final status = switch (bookingStatus) {
      'approved' => 'Disetujui',
      'completed' => 'Selesai',
      'rejected' => 'Ditolak',
      'cancelled' => 'Dibatalkan',
      _ => 'Menunggu',
    };
    final statusColor = switch (bookingStatus) {
      'approved' => const Color(0xFF16845B),
      'completed' => AppTheme.textInactive,
      'rejected' => const Color(0xFFE34D59),
      'cancelled' => AppTheme.textInactive,
      _ => const Color(0xFFB87916),
    };
    final statusBackground = switch (bookingStatus) {
      'approved' => const Color(0xFFE7F6EF),
      'completed' => const Color(0xFFEEF0F5),
      'rejected' => const Color(0xFFFFEEF0),
      'cancelled' => const Color(0xFFF0F1F4),
      _ => const Color(0xFFFFF3DB),
    };
    final photoUrl = _latestUpdate?['photoUrl']?.toString() ?? '';

    return Ink(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: InkWell(
        key: ValueKey('home-booking-${booking['id']}'),
        borderRadius: BorderRadius.circular(18),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3DB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.pets_outlined,
                      color: AppTheme.deepNavy,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking['petName']?.toString() ?? 'Hewan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${booking['petType'] ?? ''} • $cageName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppTheme.textInactive),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusBackground,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (booking['checkOutDate'] != null) ...[
                const SizedBox(height: 14),
                Container(height: 1, color: AppTheme.borderLight),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 17,
                      color: AppTheme.textInactive,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Check-out ${_formatDate(booking['checkOutDate'])}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textInactive,
                      ),
                    ),
                  ],
                ),
              ],
              if (_latestUpdate != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      if (photoUrl.isEmpty)
                        const Icon(
                          Icons.photo_outlined,
                          color: AppTheme.deepNavy,
                        )
                      else
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            photoUrl,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.photo_outlined),
                          ),
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Jurnal perawatan',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            if ((_latestUpdate!['note']?.toString() ?? '')
                                .isNotEmpty)
                              Text(
                                _latestUpdate!['note'],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppTheme.textInactive),
                              ),
                            if (_latestUpdate!['createdAt'] != null)
                              Text(
                                _formatDateTime(_latestUpdate!['createdAt']),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppTheme.textInactive),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCageCard(BuildContext context, Map<String, dynamic> cage) {
    final imageUrl = cage['imageUrl']?.toString() ?? '';

    return SizedBox(
      width: 174,
      child: InkWell(
        key: ValueKey('home-cage-${cage['id']}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CageDetailPage(
                cage: cage,
                onBookingSuccess: widget.onBookingSuccess,
              ),
            ),
          );
        },
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: imageUrl.isEmpty
                      ? _cageImagePlaceholder()
                      : Image.network(
                          imageUrl,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _cageImagePlaceholder(),
                        ),
                ),
                const SizedBox(height: 8),
                Text(
                  cage['name'].toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(cage['price'])}/malam',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cageImagePlaceholder() {
    return Container(
      color: const Color(0xFFF0F1F6),
      child: const Center(child: Icon(Icons.image_outlined)),
    );
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value.toString());
    return date == null ? value.toString() : DateFormat('d MMM').format(date);
  }

  String _formatDateTime(dynamic value) {
    final date = DateTime.tryParse(value.toString());
    return date == null
        ? value.toString()
        : DateFormat('d MMM, HH:mm').format(date);
  }
}
