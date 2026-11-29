import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/app_exception.dart';
import '../../../core/constants.dart';
import '../../../data/models/plant.dart';
import '../../../providers/api_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/plants_provider.dart';

class PlantFormScreen extends ConsumerStatefulWidget {
  final Plant? plant;

  const PlantFormScreen({super.key, this.plant});

  @override
  ConsumerState<PlantFormScreen> createState() => _PlantFormScreenState();
}

class _PlantFormScreenState extends ConsumerState<PlantFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _speciesController;
  late final TextEditingController _intervalController;
  bool _isSaving = false;
  bool _isPicking = false;
  XFile? _photo;
  Uint8List? _photoBytes;
  String? _uploadedPhotoUrl;

  Future<void> _pickPhoto() async {
    setState(() => _isPicking = true);
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (mounted) {
        setState(() {
          _photo = photo;
          _photoBytes = bytes;
          _uploadedPhotoUrl = null;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.from(error).message)),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  bool get _isEditing => widget.plant != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.plant?.name ?? '');
    _speciesController = TextEditingController(
      text: widget.plant?.species ?? '',
    );
    _intervalController = TextEditingController(
      text: widget.plant?.wateringIntervalDays.toString() ?? '7',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _speciesController.dispose();
    _intervalController.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fix the errors in the form')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final name = _nameController.text.trim();
      final species = _speciesController.text.trim();
      final interval = int.parse(_intervalController.text.trim());
      if (_photo != null && _uploadedPhotoUrl == null) {
        _uploadedPhotoUrl = await ref
            .read(fileRepositoryProvider)
            .upload(_photo!);
      }
      if (!mounted) return;
      final photoUrl = _uploadedPhotoUrl ?? widget.plant?.photoUrl;
      final notifier = ref.read(plantsProvider.notifier);

      if (_isEditing) {
        await notifier.updatePlant(
          widget.plant!.copyWith(
            photoUrl: photoUrl,
            name: name,
            species: species,
            wateringIntervalDays: interval,
          ),
        );
      } else {
        await notifier.createPlant(
          Plant(
            id: '',
            userId: ref.read(authProvider).session!.user['id'] as String,
            photoUrl: photoUrl,
            name: name,
            species: species,
            wateringIntervalDays: interval,
          ),
        );
      }

      if (mounted) {
        context.pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.from(error).message)),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? AppStrings.editPlant : AppStrings.newPlant),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Photo selection and preview
                InkWell(
                  onTap: _isSaving || _isPicking ? null : _pickPhoto,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 160,
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _photoBytes != null
                        ? Image.memory(_photoBytes!, fit: BoxFit.cover)
                        : widget.plant?.photoUrl != null
                        ? Image.network(
                            widget.plant!.photoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, error, stack) =>
                                const Icon(Icons.broken_image_outlined),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_a_photo_outlined,
                                size: 40,
                                color: cs.primary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppStrings.addPhoto,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: cs.primary,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 24),

                // Plant name (required)
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: AppStrings.plantName,
                    prefixIcon: Icon(Icons.local_florist_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return AppStrings.fieldRequired;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Species (optional)
                TextFormField(
                  controller: _speciesController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: AppStrings.species,
                    prefixIcon: Icon(Icons.eco_outlined),
                  ),
                ),
                const SizedBox(height: 16),

                // Watering interval (required, >= 1)
                TextFormField(
                  controller: _intervalController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: AppStrings.wateringInterval,
                    prefixIcon: Icon(Icons.water_drop_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return AppStrings.fieldRequired;
                    }
                    final parsed = int.tryParse(value.trim());
                    if (parsed == null ||
                        parsed < AppConstants.minWateringInterval) {
                      return AppStrings.intervalMin;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                // Save button
                FilledButton(
                  onPressed: _isSaving || _isPicking ? null : _onSave,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(AppStrings.save),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
