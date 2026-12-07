import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';

class BookingDetailPage extends StatefulWidget {
  const BookingDetailPage({
    super.key,
    required this.bookingId,
    required this.cageName,
  });

  final int bookingId;
  final String cageName;

  @override
  State<BookingDetailPage> createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends State<BookingDetailPage> {
  late Future<Map<String, dynamic>> _booking;

  @override
  void initState() {
    super.initState();
    _booking = _fetchBooking();
  }

  Future<Map<String, dynamic>> _fetchBooking() async {
    final response = await ApiService.get(
      '/api/v1/bookings/${widget.bookingId}',
    );
    if (response['success'] != true) {
      throw Exception(response['message'] ?? 'Gagal memuat detail booking.');
    }
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Booking')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _booking,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    snapshot.error.toString().replaceFirst('Exception: ', ''),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _booking = _fetchBooking()),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final booking = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _bookingSummary(booking),
              const SizedBox(height: 22),
              _sectionTitle('Riwayat Status'),
              const SizedBox(height: 8),
              _statusHistory(booking),
              const SizedBox(height: 22),
              _journalSection(booking),
            ],
          );
        },
      ),
    );
  }

  Widget _bookingSummary(Map<String, dynamic> booking) {
    final value = booking['totalPrice'];
    final price = value is num ? value : num.tryParse('$value') ?? 0;
    final dateFormat = DateFormat('d MMM yyyy');
    final checkIn = DateTime.tryParse('${booking['checkInDate']}');
    final checkOut = DateTime.tryParse('${booking['checkOutDate']}');
    final dates = checkIn == null || checkOut == null
        ? 'Tanggal belum tersedia'
        : '${dateFormat.format(checkIn)} – ${dateFormat.format(checkOut)}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.deepNavy,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            booking['petName']?.toString() ?? 'Hewan',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${booking['petType'] ?? ''} • ${widget.cageName}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  dates,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
              Text(
                NumberFormat.currency(
                  locale: 'id_ID',
                  symbol: 'Rp ',
                  decimalDigits: 0,
                ).format(price),
                style: const TextStyle(
                  color: Color(0xFFF5D565),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusHistory(Map<String, dynamic> booking) {
    final data = booking['statusHistory'];
    final events = data is List
        ? data
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList()
              .reversed
              .toList()
        : <Map<String, dynamic>>[];
    final status = booking['status']?.toString() ?? '';
    if (events.isEmpty) events.add({'status': status});
    if (status == 'pending') events.add({'status': 'approved', 'future': true});
    if (status == 'pending' || status == 'approved') {
      events.add({'status': 'completed', 'future': true});
    }

    return _panel(
      child: Column(
        children: [
          for (var i = 0; i < events.length; i++)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                events[i]['future'] == true
                    ? Icons.circle_outlined
                    : Icons.circle,
                size: 12,
                color: _statusColor(events[i]['status']?.toString() ?? ''),
              ),
              title: Text(_statusLabel(events[i]['status']?.toString() ?? '')),
              subtitle: events[i]['note']?.toString().isNotEmpty == true
                  ? Text(events[i]['note'].toString())
                  : null,
              trailing: events[i]['createdAt'] == null
                  ? null
                  : Text(
                      _formatTime(events[i]['createdAt'].toString(), true),
                      style: const TextStyle(fontSize: 10),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _journalSection(Map<String, dynamic> booking) {
    final data = booking['journals'];
    final journals = data is List
        ? data.map((item) => Map<String, dynamic>.from(item as Map)).toList()
        : <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Jurnal Foto'),
        const SizedBox(height: 10),
        if (journals.isEmpty)
          _panel(
            child: const Center(
              child: Text(
                'Belum ada jurnal foto dari admin.',
                style: TextStyle(color: AppTheme.textInactive, fontSize: 12),
              ),
            ),
          )
        else
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 14,
            childAspectRatio: 0.82,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < journals.length; i++)
                _journalCard(journals[i], i),
            ],
          ),
      ],
    );
  }

  Widget _journalCard(Map<String, dynamic> journal, int index) {
    final time = journal['createdAt']?.toString();
    final note = journal['note']?.toString() ?? '';

    return Transform.rotate(
      angle: index.isEven ? -0.015 : 0.015,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTheme.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Image.network(
                    journal['photoUrl']?.toString() ?? '',
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Center(child: Icon(Icons.photo_outlined)),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_journalType(journal['type']?.toString() ?? '')}'
                  '${time == null ? '' : ' · ${_formatTime(time)}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10),
                ),
                if (note.isNotEmpty)
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textInactive,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            top: -8,
            left: 0,
            right: 0,
            child: Center(
              child: Transform.rotate(
                angle: -0.04,
                child: Image.asset(
                  'assets/torn-masking-tape-112px.png',
                  width: 72,
                  height: 30,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
    title,
    style: Theme.of(
      context,
    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
  );

  Widget _panel({required Widget child}) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.borderLight),
    ),
    child: child,
  );

  String _statusLabel(String status) => switch (status) {
    'approved' => 'Disetujui',
    'completed' => 'Selesai',
    'rejected' => 'Ditolak',
    'cancelled' => 'Dibatalkan',
    _ => 'Menunggu',
  };

  Color _statusColor(String status) => switch (status) {
    'approved' => const Color(0xFF219A6B),
    'completed' => AppTheme.textInactive,
    'rejected' => const Color(0xFFE45D68),
    _ => AppTheme.deepNavy,
  };

  String _journalType(String type) => switch (type) {
    'feeding' => 'Makan',
    'bathing' => 'Mandi',
    'playtime' => 'Bermain',
    'health_check' => 'Cek kesehatan',
    _ => 'Perawatan',
  };

  String _formatTime(String value, [bool withDate = false]) {
    final date = DateTime.tryParse(value);
    if (date == null) return '';
    return DateFormat(withDate ? 'd MMM, HH:mm' : 'HH:mm').format(date);
  }
}
