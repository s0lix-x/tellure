import 'package:flutter/material.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';

class EditCagePage extends StatefulWidget {
  const EditCagePage({super.key, required this.cage});

  final Map<String, dynamic> cage;

  @override
  State<EditCagePage> createState() => _EditCagePageState();
}

class _EditCagePageState extends State<EditCagePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _error;
  bool _isAvailable = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.cage['name']?.toString() ?? '';
    _priceController.text = widget.cage['price']?.toString() ?? '';
    _descriptionController.text = widget.cage['description']?.toString() ?? '';
    _isAvailable = widget.cage['isAvailable'] == true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final id = widget.cage['id'];
    final fields = {
      'name': _nameController.text.trim(),
      'price': _priceController.text.trim(),
      'description': _descriptionController.text.trim(),
    };

    try {
      final response = await ApiService.put('/api/v1/cages/$id', {
        ...fields,
        'price': int.parse(_priceController.text.trim()),
        'isAvailable': _isAvailable,
      });
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Gagal menyimpan kandang.');
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.cage['imageUrl']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Kandang')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
          children: [
            const Text(
              'Foto Kandang',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Container(
              height: 190,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderLight),
              ),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      width: double.infinity,
                      height: 190,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.image_outlined, size: 40),
                    )
                  : const Icon(Icons.image_outlined, size: 40),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameController,
              enabled: !_saving,
              decoration: const InputDecoration(labelText: 'Nama Kandang'),
              validator: (value) => value == null || value.trim().length < 3
                  ? 'Nama minimal 3 karakter.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              enabled: !_saving,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Harga per Malam'),
              validator: (value) => (int.tryParse(value ?? '') ?? 0) <= 0
                  ? 'Masukkan harga yang valid.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              enabled: !_saving,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Deskripsi'),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Kandang Aktif'),
              subtitle: const Text('Kandang aktif tampil untuk customer.'),
              value: _isAvailable,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _isAvailable = value),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan Perubahan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
