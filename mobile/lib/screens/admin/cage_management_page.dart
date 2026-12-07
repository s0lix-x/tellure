import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';
import 'edit_cage_page.dart';

class CageManagementPage extends StatefulWidget {
  const CageManagementPage({super.key});

  @override
  State<CageManagementPage> createState() => _CageManagementPageState();
}

class _CageManagementPageState extends State<CageManagementPage> {
  final _picker = ImagePicker();
  List<Map<String, dynamic>> _cages = [];
  String _search = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCages();
  }

  Future<void> _loadCages() async {
    setState(() {
      _loading = true;
      _error = null;
    });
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
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _showForm() async {
    final formKey = GlobalKey<FormState>();
    var name = '';
    var price = '';
    var description = '';
    String? imagePath;
    String? error;

    final data = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Tambah Kandang',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      textCapitalization: TextCapitalization.words,
                      onChanged: (value) => name = value,
                      decoration: const InputDecoration(
                        labelText: 'Nama Kandang',
                        fillColor: AppTheme.warmCloud,
                      ),
                      validator: (value) =>
                          value == null || value.trim().length < 3
                          ? 'Nama minimal 3 karakter.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      keyboardType: TextInputType.number,
                      onChanged: (value) => price = value,
                      decoration: const InputDecoration(
                        labelText: 'Harga per Malam',
                        prefixText: 'Rp  ',
                        fillColor: AppTheme.warmCloud,
                      ),
                      validator: (value) =>
                          (int.tryParse(value ?? '') ?? 0) <= 0
                          ? 'Masukkan harga yang valid.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      maxLines: 3,
                      onChanged: (value) => description = value,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi (opsional)',
                        fillColor: AppTheme.warmCloud,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final image = await _picker.pickImage(
                          source: ImageSource.gallery,
                        );
                        if (image != null) {
                          setSheetState(() {
                            imagePath = image.path;
                            error = null;
                          });
                        }
                      },
                      icon: Icon(
                        imagePath == null
                            ? Icons.add_photo_alternate_outlined
                            : Icons.check_circle_outline,
                      ),
                      label: Text(
                        imagePath == null
                            ? 'Pilih Foto Kandang'
                            : 'Foto Kandang Dipilih',
                      ),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        if (imagePath == null) {
                          setSheetState(
                            () => error = 'Foto kandang wajib dipilih.',
                          );
                          return;
                        }
                        Navigator.pop(sheetContext, {
                          'name': name.trim(),
                          'price': price.trim(),
                          if (description.trim().isNotEmpty)
                            'description': description.trim(),
                        });
                      },
                      child: const Text('Simpan Kandang'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (data == null) return;

    try {
      final response = await ApiService.sendImage(
        '/api/v1/cages',
        data,
        imagePath!,
      );
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Gagal menyimpan kandang.');
      }
      _loadCages();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    }
  }

  Future<void> _deleteCage(Map<String, dynamic> cage) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus kandang?'),
        content: Text('Hapus ${cage['name']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final response = await ApiService.delete('/api/v1/cages/${cage['id']}');
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Gagal menghapus kandang.');
      }
      setState(() {
        _cages.removeWhere((item) => item['id'] == cage['id']);
      });
    } catch (error) {
      if (!mounted) return;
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
          onPressed: _loadCages,
          child: Text('Gagal memuat kandang. Coba lagi. $_error'),
        ),
      );
    }

    final filtered = _cages.where((cage) {
      final name = cage['name']?.toString().toLowerCase() ?? '';
      return cage['isAvailable'] != false &&
          name.contains(_search.toLowerCase());
    }).toList();

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 80),
          children: [
            Text(
              'Kelola Kandang',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            Text(
              '${_cages.length} kandang terdaftar',
              style: const TextStyle(
                color: AppTheme.textInactive,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              onChanged: (value) => setState(() => _search = value),
              decoration: const InputDecoration(
                hintText: 'Cari kandang...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 8),
            if (filtered.isEmpty)
              const Text(
                'Kandang tidak ditemukan.',
                textAlign: TextAlign.center,
              )
            else
              for (final cage in filtered) _cageCard(cage),
          ],
        ),
        Positioned(
          right: 4,
          bottom: 12,
          child: FloatingActionButton(
            onPressed: () => _showForm(),
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }

  Widget _cageCard(Map<String, dynamic> cage) {
    final imageUrl = cage['imageUrl']?.toString() ?? '';
    final available = cage['isAvailable'] == true;
    final price = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(num.tryParse(cage['price'].toString()) ?? 0);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 52,
              height: 58,
              child: imageUrl.isEmpty
                  ? const Icon(Icons.image_outlined)
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.image_outlined),
                    ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cage['name']?.toString() ?? 'Kandang',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text('$price/malam', style: const TextStyle(fontSize: 10)),
                Text(
                  available ? 'Tersedia' : 'Tidak tersedia',
                  style: TextStyle(
                    color: available ? Colors.green : Colors.red,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () async {
              final saved = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => EditCagePage(cage: cage),
                ),
              );
              if (saved == true) _loadCages();
            },
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
          IconButton(
            onPressed: () => _deleteCage(cage),
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
          ),
        ],
      ),
    );
  }
}
