import 'package:flutter/material.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';
import 'upload_journal_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _checkInsToday = 0;
  int _pendingBookings = 0;
  List<Map<String, dynamic>> _journalTasks = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final responses = await Future.wait([
        ApiService.get('/api/v1/bookings'),
        ApiService.get('/api/v1/cages'),
      ]);
      if (responses[0]['success'] != true) {
        throw Exception(responses[0]['message'] ?? 'Gagal memuat booking.');
      }
      if (responses[1]['success'] != true) {
        throw Exception(responses[1]['message'] ?? 'Gagal memuat kandang.');
      }

      final bookings = (responses[0]['data'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      final cageNames = <int, String>{};
      for (final item in responses[1]['data'] as List) {
        final cage = Map<String, dynamic>.from(item as Map);
        final id = int.tryParse(cage['id'].toString());
        if (id != null) cageNames[id] = cage['name']?.toString() ?? 'Kandang';
      }

      final today = DateTime.now();
      final checkInsToday = bookings
          .where(
            (booking) =>
                booking['status'] == 'approved' &&
                _isToday(booking['checkInDate'], today),
          )
          .length;
      final pendingBookings = bookings
          .where((booking) => booking['status'] == 'pending')
          .length;
      final journalTasks = <Map<String, dynamic>>[];

      for (final booking in bookings.where(
        (item) => item['status'] == 'approved' && _isStayingToday(item, today),
      )) {
        final response = await ApiService.get(
          '/api/v1/care-updates?bookingId=${booking['id']}',
        );
        if (response['success'] != true) {
          throw Exception(response['message'] ?? 'Gagal memuat jurnal.');
        }

        final updates = response['data'] as List;
        if (updates.any((item) {
          final update = Map<String, dynamic>.from(item as Map);
          return _isToday(update['createdAt'], today);
        })) {
          continue;
        }

        final cageId = int.tryParse(booking['cageId'].toString());
        journalTasks.add({
          ...booking,
          'cageName': cageNames[cageId] ?? 'Kandang',
        });
      }

      if (!mounted) return;
      setState(() {
        _checkInsToday = checkInsToday;
        _pendingBookings = pendingBookings;
        _journalTasks = journalTasks;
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

  bool _isToday(dynamic value, DateTime today) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    return date != null &&
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
  }

  bool _isStayingToday(Map<String, dynamic> booking, DateTime today) {
    final checkIn = DateTime.tryParse(booking['checkInDate']?.toString() ?? '');
    final checkOut = DateTime.tryParse(
      booking['checkOutDate']?.toString() ?? '',
    );
    if (checkIn == null || checkOut == null) return false;

    final date = DateTime(today.year, today.month, today.day);
    final start = DateTime(checkIn.year, checkIn.month, checkIn.day);
    final end = DateTime(checkOut.year, checkOut.month, checkOut.day);
    return !date.isBefore(start) && !date.isAfter(end);
  }

  Future<void> _openUpload(Map<String, dynamic> booking) async {
    final uploaded = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => UploadJournalPage(
          bookingId: int.parse(booking['id'].toString()),
          petName: booking['petName']?.toString() ?? 'Hewan',
        ),
      ),
    );
    if (uploaded == true) _loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            TextButton(
              onPressed: _loadDashboard,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            children: [
              Image.asset('assets/logotellure.png', width: 28, height: 28),
              const SizedBox(width: 8),
              Text(
                'tellure',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Dashboard',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            _todayLabel(),
            style: const TextStyle(
              color: AppTheme.textInactive,
              fontSize: 10,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: _statCard('Check-in Hari Ini', _checkInsToday)),
              const SizedBox(width: 10),
              Expanded(
                child: _statCard('Menunggu Persetujuan', _pendingBookings),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _journalAlert(),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Perlu Jurnal Hari Ini',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${_journalTasks.length} TERSISA',
                style: const TextStyle(
                  color: Color(0xFFE34D59),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_journalTasks.isEmpty)
            _emptyJournalMessage()
          else
            for (final task in _journalTasks) _journalTask(task),
        ],
      ),
    );
  }

  Widget _statCard(String title, int value) => Container(
    height: 82,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppTheme.borderLight),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 11)),
        const Spacer(),
        Text(
          '$value',
          style: const TextStyle(
            color: AppTheme.deepNavy,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _journalAlert() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF0F1),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFFFD5D9)),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.warning_amber_rounded,
          color: Color(0xFFE34D59),
          size: 20,
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Jurnal Belum Diunggah',
            style: TextStyle(
              color: Color(0xFFB52F40),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          '${_journalTasks.length}',
          style: const TextStyle(
            color: Color(0xFFE34D59),
            fontSize: 23,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _journalTask(Map<String, dynamic> booking) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.borderLight),
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0xFFF0F1F8),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.photo_outlined, color: AppTheme.textInactive),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                booking['petName']?.toString() ?? 'Hewan',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                booking['cageName']?.toString() ?? 'Kandang',
                style: const TextStyle(
                  color: AppTheme.textInactive,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        ElevatedButton(
          onPressed: () => _openUpload(booking),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            textStyle: const TextStyle(fontSize: 11),
          ),
          child: const Text('Unggah Foto'),
        ),
      ],
    ),
  );

  Widget _emptyJournalMessage() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.borderLight),
    ),
    child: const Text(
      'Tidak ada jurnal yang perlu diunggah.',
      style: TextStyle(color: AppTheme.textInactive, fontSize: 12),
    ),
  );

  String _todayLabel() {
    const weekdays = [
      'SENIN',
      'SELASA',
      'RABU',
      'KAMIS',
      'JUMAT',
      'SABTU',
      'MINGGU',
    ];
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MEI',
      'JUN',
      'JUL',
      'AGU',
      'SEP',
      'OKT',
      'NOV',
      'DES',
    ];
    final date = DateTime.now();
    return '${weekdays[date.weekday - 1]}, ${date.day} '
        '${months[date.month - 1]} ${date.year}';
  }
}
