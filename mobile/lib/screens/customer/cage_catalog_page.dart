import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/api_client.dart';
import 'cage_detail_page.dart';

class CageCatalogPage extends StatefulWidget {
  const CageCatalogPage({super.key, this.onBookingSuccess});

  final VoidCallback? onBookingSuccess;

  @override
  State<CageCatalogPage> createState() => _CageCatalogPageState();
}

class _CageCatalogPageState extends State<CageCatalogPage> {
  List<Map<String, dynamic>> _cages = [];
  String _search = '';
  String _error = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCages();
  }

  Future<void> _loadCages() async {
    try {
      final response = await ApiService.get('/api/v1/cages');
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Gagal memuat kandang.');
      }

      final cages = (response['data'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      if (!mounted) return;
      setState(() {
        _cages = cages;
        _loading = false;
        _error = '';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error),
            TextButton(
              onPressed: () {
                setState(() {
                  _loading = true;
                  _error = '';
                });
                _loadCages();
              },
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    final filteredCages = _cages.where((cage) {
      final name = cage['name'].toString().toLowerCase();
      return name.contains(_search.toLowerCase());
    }).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kandang',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('cage-search'),
            onChanged: (value) => setState(() => _search = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Cari kandang...',
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filteredCages.isEmpty
                ? const Center(child: Text('Kandang tidak ditemukan.'))
                : GridView.builder(
                    itemCount: filteredCages.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 0.72,
                        ),
                    itemBuilder: (context, index) =>
                        _buildCageCard(filteredCages[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCageCard(Map<String, dynamic> cage) {
    final imageUrl = cage['imageUrl']?.toString() ?? '';
    final available = cage['isAvailable'] == true;
    final price = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(cage['price']);

    return InkWell(
      key: ValueKey('cage-card-${cage['id']}'),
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
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: imageUrl.isEmpty
                    ? Container(
                        color: const Color(0xFFF0F1F6),
                        child: const Center(child: Icon(Icons.image_outlined)),
                      )
                    : Image.network(
                        imageUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: const Color(0xFFF0F1F6),
                          child: const Center(
                            child: Icon(Icons.image_outlined),
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                cage['name'].toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text('$price/malam'),
              Text(
                available ? 'Tersedia' : 'Tidak tersedia',
                style: TextStyle(
                  color: available ? Colors.green : Colors.orange,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
