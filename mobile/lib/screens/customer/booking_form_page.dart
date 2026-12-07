import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({super.key, required this.cage});

  final Map<String, dynamic> cage;

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  static const _defaultPetTypes = ['cat', 'dog', 'rabbit', 'bird', 'hamster'];

  final _formKey = GlobalKey<FormState>();
  final _petNameController = TextEditingController();
  final _petDescriptionController = TextEditingController();

  List<Map<String, dynamic>> _services = [];
  DateTime? _checkInDate;
  DateTime? _checkOutDate;
  String? _selectedPetType;
  final Set<int> _selectedServiceIds = {};
  String? _serviceError;
  bool _loadingServices = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final acceptedTypes = _acceptedTypes;
    if (acceptedTypes.length == 1) {
      _selectedPetType = acceptedTypes.first;
    }
    _loadServices();
  }

  @override
  void dispose() {
    _petNameController.dispose();
    _petDescriptionController.dispose();
    super.dispose();
  }

  List<String> get _acceptedTypes {
    final value = widget.cage['acceptedTypes'];
    if (value is! String || value.isEmpty) return _defaultPetTypes;

    try {
      final decoded = jsonDecode(value);
      if (decoded is! List) return _defaultPetTypes;
      final types = decoded.map((type) => type.toString()).toSet().toList();
      return types.isEmpty ? _defaultPetTypes : types;
    } on FormatException {
      return _defaultPetTypes;
    }
  }

  Future<void> _loadServices() async {
    try {
      final response = await ApiService.get('/api/v1/services');
      if (response['success'] != true) {
        throw Exception(
          response['message'] ?? 'Gagal memuat layanan tambahan.',
        );
      }

      final services = (response['data'] as List)
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _services = services;
        _serviceError = null;
        _loadingServices = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _serviceError = error.toString().replaceFirst('Exception: ', '');
        _loadingServices = false;
      });
    }
  }

  Future<void> _chooseDate({required bool checkIn}) async {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final firstDate = checkIn
        ? todayDate
        : (_checkInDate ?? todayDate).add(const Duration(days: 1));
    final selectedDate = checkIn ? _checkInDate : _checkOutDate;
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? firstDate,
      firstDate: firstDate,
      lastDate: DateTime(firstDate.year + 1, firstDate.month, firstDate.day),
    );
    if (date == null) return;

    setState(() {
      if (checkIn) {
        _checkInDate = date;
        if (_checkOutDate != null && !_checkOutDate!.isAfter(date)) {
          _checkOutDate = null;
        }
      } else {
        _checkOutDate = date;
      }
    });
  }

  Future<void> _submitBooking() async {
    if (!_formKey.currentState!.validate()) return;
    if (_checkInDate == null || _checkOutDate == null) {
      _showMessage('Pilih tanggal masuk dan keluar dulu.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final data = <String, dynamic>{
        'cageId': widget.cage['id'],
        'petName': _petNameController.text.trim(),
        'petType': _selectedPetType!,
        'checkInDate': DateFormat('yyyy-MM-dd').format(_checkInDate!),
        'checkOutDate': DateFormat('yyyy-MM-dd').format(_checkOutDate!),
        'serviceIds': _selectedServiceIds.toList(),
        if (_petDescriptionController.text.trim().isNotEmpty)
          'petDescription': _petDescriptionController.text.trim(),
      };
      final response = await ApiService.post('/api/v1/bookings', data);
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Booking gagal diajukan.');
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  num get _cagePrice => num.tryParse(widget.cage['price'].toString()) ?? 0;

  int get _nights {
    if (_checkInDate == null || _checkOutDate == null) return 0;
    return _checkOutDate!.difference(_checkInDate!).inDays;
  }

  List<Map<String, dynamic>> get _selectedServices => _services.where((
    service,
  ) {
    return _selectedServiceIds.contains(int.tryParse(service['id'].toString()));
  }).toList();

  num get _servicePrice => _selectedServices.fold<num>(
    0,
    (total, service) =>
        total + (num.tryParse(service['price'].toString()) ?? 0),
  );

  int get _nightsToCharge => _nights > 0 ? _nights : 1;

  num get _totalPrice => (_cagePrice * _nightsToCharge) + _servicePrice;

  String _formatPrice(num price) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(price);
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Pilih tanggal';
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Widget _dateButton({
    required Key key,
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF0F8),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                size: 18,
                color: AppTheme.deepNavy,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textInactive,
                      ),
                    ),
                    Text(
                      _formatDate(date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.cage['imageUrl']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Form Booking')),
      body: Form(
        key: _formKey,
        child: ListView(
          key: const ValueKey('booking-form-list'),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _sectionTitle('Kandang'),
            Card(
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 56,
                    height: 56,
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
                title: Text(
                  widget.cage['name']?.toString() ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text('${_formatPrice(_cagePrice)}/malam'),
              ),
            ),
            const SizedBox(height: 16),
            _sectionTitle('Data Hewan'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nama Hewan',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textInactive,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      key: const ValueKey('booking-pet-name'),
                      controller: _petNameController,
                      decoration: _inputDecoration('Masukkan nama hewan'),
                      validator: (value) {
                        if ((value ?? '').trim().length < 2) {
                          return 'Nama hewan minimal 2 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Jenis Hewan',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textInactive,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      key: const ValueKey('booking-pet-type'),
                      initialValue: _selectedPetType,
                      isExpanded: true,
                      menuMaxHeight: 280,
                      items: _acceptedTypes
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(
                                _animalName(type),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setState(() => _selectedPetType = value),
                      decoration: _inputDecoration('Pilih jenis hewan'),
                      validator: (value) =>
                          value == null ? 'Pilih jenis hewan.' : null,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Catatan tambahan (opsional)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textInactive,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      key: const ValueKey('booking-pet-description'),
                      controller: _petDescriptionController,
                      minLines: 2,
                      maxLines: 3,
                      decoration: _inputDecoration(
                        'Contoh: alergi makanan atau obat',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _sectionTitle('Tanggal'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _dateButton(
                      key: const ValueKey('booking-check-in'),
                      label: 'Check-in',
                      date: _checkInDate,
                      onTap: () => _chooseDate(checkIn: true),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: AppTheme.deepNavy,
                      ),
                    ),
                    _dateButton(
                      key: const ValueKey('booking-check-out'),
                      label: 'Check-out',
                      date: _checkOutDate,
                      onTap: () => _chooseDate(checkIn: false),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _sectionTitle('Layanan Tambahan'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildServices(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppTheme.borderLight)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _stickyPriceRow(
                _nights == 0
                    ? 'Kandang (per malam)'
                    : 'Kandang ($_nights malam)',
                _formatPrice(_cagePrice * _nightsToCharge),
              ),
              const SizedBox(height: 5),
              _stickyPriceRow(
                _selectedServices.isEmpty
                    ? 'Layanan tambahan'
                    : 'Layanan: ${_selectedServices.map((service) => service['name'].toString()).join(', ')}',
                _formatPrice(_servicePrice),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1, color: Color(0xFFE9EAF0)),
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nights == 0 ? 'Estimasi 1 malam' : 'Total pesanan',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppTheme.textInactive),
                        ),
                        Text(
                          _formatPrice(_totalPrice),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: AppTheme.deepNavy,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 140,
                    height: 48,
                    child: FilledButton(
                      key: const ValueKey('booking-submit'),
                      onPressed: _submitting ? null : _submitBooking,
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Booking'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServices() {
    if (_loadingServices) {
      return const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (_serviceError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_serviceError!),
          TextButton(
            onPressed: () {
              setState(() {
                _loadingServices = true;
                _serviceError = null;
              });
              _loadServices();
            },
            child: const Text('Coba lagi'),
          ),
        ],
      );
    }
    if (_services.isEmpty) {
      return const Text('Belum ada layanan tambahan.');
    }

    return Column(
      children: [
        for (var index = 0; index < _services.length; index++) ...[
          if (index > 0) const SizedBox(height: 8),
          _buildServiceRow(_services[index]),
        ],
      ],
    );
  }

  Widget _buildServiceRow(Map<String, dynamic> service) {
    final serviceId = int.tryParse(service['id'].toString());
    if (serviceId == null) return const SizedBox.shrink();
    final selected = _selectedServiceIds.contains(serviceId);
    final price = num.tryParse(service['price'].toString()) ?? 0;

    return CheckboxListTile(
      value: selected,
      onChanged: (checked) {
        setState(() {
          if (checked == true) {
            _selectedServiceIds.add(serviceId);
          } else {
            _selectedServiceIds.remove(serviceId);
          }
        });
      },
      title: Text(
        service['name']?.toString() ?? '',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: const Color(0xFF596174),
        ),
      ),
      secondary: Text(
        _formatPrice(price),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: const Color(0xFF777E8E),
        ),
      ),
      activeColor: AppTheme.deepNavy,
      side: const BorderSide(color: Color(0xFFCDD1DC)),
      selected: selected,
      selectedTileColor: const Color(0xFFF2F3F8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      dense: true,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  String _animalName(String type) =>
      const {
        'cat': 'Kucing',
        'dog': 'Anjing',
        'rabbit': 'Kelinci',
        'bird': 'Burung',
        'hamster': 'Hamster',
      }[type.toLowerCase()] ??
      type;

  Widget _stickyPriceRow(String label, String price) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppTheme.textInactive),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          price,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: const Color(0xFF596174),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFEEF0F8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: const BorderSide(color: AppTheme.deepNavy, width: 1),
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
