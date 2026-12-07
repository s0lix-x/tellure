import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'booking_form_page.dart';

class CageDetailPage extends StatefulWidget {
  const CageDetailPage({
    super.key,
    required this.cage,
    this.onBookingSuccess,
  });

  final Map<String, dynamic> cage;
  final VoidCallback? onBookingSuccess;

  @override
  State<CageDetailPage> createState() => _CageDetailPageState();
}

class _CageDetailPageState extends State<CageDetailPage> {
  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.cage['imageUrl']?.toString() ?? '';
    final description = widget.cage['description']?.toString() ?? '';
    final price = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(widget.cage['price']);
    final available = widget.cage['isAvailable'] == true;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kandang')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 220,
                width: double.infinity,
                child: imageUrl.isEmpty
                    ? _imagePlaceholder()
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _imagePlaceholder(),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.cage['name']?.toString() ?? '',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '$price/malam',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Deskripsi',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE8E9F0))),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Harga/malam',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      price,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: available
                      ? () async {
                          final booked = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  BookingFormPage(cage: widget.cage),
                            ),
                          );
                          if (booked == true && mounted) {
                            widget.onBookingSuccess?.call();
                            Navigator.pop(context);
                          }
                        }
                      : null,
                  child: Text(
                    available ? 'Booking Sekarang' : 'Tidak tersedia',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: const Color(0xFFF0F1F6),
      child: const Center(child: Icon(Icons.image_outlined)),
    );
  }
}
