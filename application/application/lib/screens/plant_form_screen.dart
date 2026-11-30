import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, PlatformException;
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/plant.dart';
import '../data/result.dart';
import '../models/garden_model.dart';
import '../widgets/error_view.dart';
import '../widgets/plant_photo.dart';
import '../widgets/ui_helpers.dart';

class PlantFormScreen extends StatefulWidget {
  const PlantFormScreen({super.key, this.id});
  final int? id;
  @override
  State<PlantFormScreen> createState() => _PlantFormScreenState();
}

class _PlantFormScreenState extends State<PlantFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _species = TextEditingController();
  final _interval = TextEditingController(text: '7');
  bool _loaded = false;
  bool _busy = false;
  XFile? _photo;
  Uint8List? _preview;
  String? _photoUrl;
  @override
  void initState() {
    super.initState();
    _loaded = widget.id == null;
    if (!_loaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
  }

  Future<void> _load() async {
    final model = context.read<GardenModel>();
    await model.loadDetail(widget.id!);
    if (!mounted || model.detailError != null || model.selectedPlant == null) {
      return;
    }
    final plant = model.selectedPlant!;
    setState(() {
      _name.text = plant.name;
      _species.text = plant.species;
      _interval.text = '${plant.wateringIntervalDays}';
      _photoUrl = plant.photoUrl;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _species.dispose();
    _interval.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() => _busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          _photo = file;
          _preview = bytes;
          _photoUrl = null;
        });
      }
    } on PlatformException {
      if (mounted) showMessage(context, 'Не удалось выбрать фото');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final model = context.read<GardenModel>();
    if (_photo != null && _photoUrl == null) {
      final result = await model.uploadPhoto(_photo!);
      if (!mounted) return;
      switch (result) {
        case Ok(:final value):
          _photoUrl = value;
        case Err(:final msg):
          setState(() => _busy = false);
          showMessage(context, msg);
          return;
      }
    }
    final error = await model.savePlant(
      Plant(
        id: widget.id ?? 0,
        name: _name.text.trim(),
        species: _species.text.trim(),
        wateringIntervalDays: int.parse(_interval.text),
        photoUrl: _photoUrl,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showMessage(context, error ?? 'Растение сохранено');
    if (error == null) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/plants');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<GardenModel>();
    final Widget body;
    if (!_loaded && model.detailError != null) {
      body = ErrorView(message: model.detailError!, onRetry: _load);
    } else if (!_loaded) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_preview != null)
                  Image.memory(_preview!, height: 160, fit: BoxFit.cover)
                else
                  PlantPhoto(url: _photoUrl),
                TextButton.icon(
                  onPressed: _busy ? null : _pickPhoto,
                  icon: const Icon(Icons.photo_outlined),
                  label: const Text('Выбрать фото'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Название'),
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Введите название' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _species,
                  decoration: const InputDecoration(
                    labelText: 'Вид (необязательно)',
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _interval,
                  decoration: const InputDecoration(
                    labelText: 'Интервал полива, дней',
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: _busy ? null : (_) => _save(),
                  validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1
                      ? 'Интервал — минимум 1 день'
                      : null,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Подождите…' : 'Сохранить'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.id == null ? 'Новое растение' : 'Редактирование'),
      ),
      body: body,
    );
  }
}
