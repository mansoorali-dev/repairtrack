import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/helpers.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../../injection.dart';

class NewJobPage extends StatefulWidget {
  const NewJobPage({super.key});
  @override
  State<NewJobPage> createState() => _NewJobPageState();
}

class _NewJobPageState extends State<NewJobPage> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _device = TextEditingController();
  final _fault = TextEditingController();
  final _estimate = TextEditingController();
  final _advance = TextEditingController();
  final _tech = TextEditingController();
  String? _photo;
  bool _saving = false;

  Future<void> _pickPhoto(ImageSource source) async {
    final f = await ImagePicker().pickImage(source: source, imageQuality: 70, maxWidth: 1280);
    if (f == null) return;
    final saved = await keepPhoto(f.path);
    setState(() => _photo = saved);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await sl<CreateJob>()(NewJob(
        customerName: _name.text,
        phone: _phone.text,
        deviceModel: _device.text,
        fault: _fault.text,
        estimate: double.tryParse(_estimate.text) ?? 0,
        advance: double.tryParse(_advance.text) ?? 0,
        technician: _tech.text,
        photoPath: _photo,
      ));
      if (mounted) Navigator.pop(context);
    } on DomainException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(TextEditingController c, String label,
          {TextInputType? type, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: type,
          maxLines: lines,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New repair job')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _field(_name, 'Customer name'),
          _field(_phone, 'Phone (03xx...)', type: TextInputType.phone),
          _field(_device, 'Device (e.g. Samsung A14)'),
          _field(_fault, 'Fault', lines: 2),
          _field(_estimate, 'Estimate (Rs)', type: TextInputType.number),
          _field(_advance, 'Advance paid (Rs)', type: TextInputType.number),
          _field(_tech, 'Assign technician (name, optional)'),
          if (_photo != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Image.file(File(_photo!), height: 160),
            ),
          Row(
            children: [
              OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera')),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo),
                  label: const Text('Gallery')),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save job'),
          ),
        ],
      ),
    );
  }
}
