import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/api_client.dart';
import '../../config/app_theme.dart';

class UploadJournalPage extends StatefulWidget {
  const UploadJournalPage({
    super.key,
    required this.bookingId,
    required this.petName,
  });

  final int bookingId;
  final String petName;

  @override
  State<UploadJournalPage> createState() => _UploadJournalPageState();
}

class _UploadJournalPageState extends State<UploadJournalPage> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  final _picker = ImagePicker();
  String _type = 'feeding';
  String? _imagePath;
  String? _error;
  bool _uploading = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    try {
      final image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null && mounted) {
        setState(() {
          _imagePath = image.path;
          _error = null;
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _upload() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imagePath == null) {
      setState(() => _error = 'Pilih foto jurnal terlebih dahulu.');
      return;
    }

    setState(() {
      _uploading = true;
      _error = null;
    });

    try {
      final note = _noteController.text.trim();
      final response = await ApiService.sendImage('/api/v1/care-updates', {
        'bookingId': widget.bookingId.toString(),
        'type': _type,
        if (note.isNotEmpty) 'note': note,
      }, _imagePath!);
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Gagal mengunggah jurnal.');
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Unggah Jurnal')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Jurnal untuk ${widget.petName}',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _uploading ? null : _choosePhoto,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 190,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: _imagePath == null
                      ? const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 34,
                              color: AppTheme.textInactive,
                            ),
                            SizedBox(height: 8),
                            Text('Pilih foto dari galeri'),
                          ],
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.file(
                            File(_imagePath!),
                            width: double.infinity,
                            height: 190,
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(labelText: 'Jenis Jurnal'),
                items: const [
                  DropdownMenuItem(
                    value: 'feeding',
                    child: Text('Pemberian Makan'),
                  ),
                  DropdownMenuItem(value: 'bathing', child: Text('Mandi')),
                  DropdownMenuItem(value: 'playtime', child: Text('Bermain')),
                  DropdownMenuItem(
                    value: 'health_check',
                    child: Text('Pemeriksaan Kesehatan'),
                  ),
                ],
                onChanged: _uploading
                    ? null
                    : (value) {
                        if (value != null) setState(() => _type = value);
                      },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteController,
                enabled: !_uploading,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  final note = value?.trim() ?? '';
                  if (note.isNotEmpty && note.length < 3) {
                    return 'Catatan minimal 3 karakter.';
                  }
                  return null;
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _uploading ? null : _upload,
                child: _uploading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Unggah Jurnal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
