import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/garden_model.dart';
import 'ui_helpers.dart';

class WateringDialog extends StatefulWidget {
  const WateringDialog({super.key, required this.plantId});
  final int plantId;
  @override
  State<WateringDialog> createState() => _WateringDialogState();
}

class _WateringDialogState extends State<WateringDialog> {
  final _note = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final error = await context.read<GardenModel>().addWatering(
      widget.plantId,
      _note.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showMessage(context, error ?? 'Полив отмечен');
    if (error == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Отметить полив'),
    content: TextField(
      controller: _note,
      decoration: const InputDecoration(labelText: 'Заметка (необязательно)'),
      maxLines: 2,
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.pop(context),
        child: const Text('Отмена'),
      ),
      FilledButton(
        onPressed: _busy ? null : _save,
        child: Text(_busy ? 'Подождите…' : 'Сохранить'),
      ),
    ],
  );
}
