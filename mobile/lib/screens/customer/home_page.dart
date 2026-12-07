import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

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
        for (final item in bookings) {
          final booking = Map<String, dynamic>.from(item as Map);
          if (booking['status'] == 'approved' ||
              booking['status'] == 'pending') {
            _booking = booking;
            break;
          }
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
    final cageName = cage.isEmpty ? '' : cage.first['name'].toString();
    final status = booking['status'] == 'approved' ? 'Disetujui' : 'Menunggu';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            booking['petName']?.toString() ?? '',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(booking['petType']?.toString() ?? ''),
          if (cageName.isNotEmpty) Text(cageName),
          Text('Status: $status'),
          if (booking['checkOutDate'] != null)
            Text('Check-out ${_formatDate(booking['checkOutDate'])}'),
          if (_latestUpdate != null) ...[
            const Divider(),
            if ((_latestUpdate!['photoUrl']?.toString() ?? '').isNotEmpty)
              Image.network(
                _latestUpdate!['photoUrl'],
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            Text(_latestUpdate!['note']?.toString() ?? ''),
            if (_latestUpdate!['createdAt'] != null)
              Text(_formatDateTime(_latestUpdate!['createdAt'])),
          ],
        ],
      ),
    );
  }

  Widget _buildCageCard(BuildContext context, Map<String, dynamic> cage) {
    final imageUrl = cage['imageUrl']?.toString() ?? '';

    return SizedBox(
      width: 174,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: imageUrl.isEmpty
                    ? const SizedBox()
                    : Image.network(
                        imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox(),
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                cage['name'].toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              Text(
                '${NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(cage['price'])}/malam',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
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
