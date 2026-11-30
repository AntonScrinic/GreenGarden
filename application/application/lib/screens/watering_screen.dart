import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/garden_model.dart';
import '../widgets/error_view.dart';
import '../widgets/ui_helpers.dart';
import '../widgets/watering_dialog.dart';

class WateringScreen extends StatefulWidget {
  const WateringScreen({super.key, required this.id});
  final int id;
  @override
  State<WateringScreen> createState() => _WateringScreenState();
}

class _WateringScreenState extends State<WateringScreen> {
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GardenModel>().loadDetail(widget.id);
    });
  }

  Future<void> _delete(int id) async {
    if (!await confirm(context, 'Удалить запись полива?') || !mounted) return;
    setState(() => _busy = true);
    final error = await context.read<GardenModel>().deleteWatering(id);
    if (!mounted) return;
    setState(() => _busy = false);
    showMessage(context, error ?? 'Запись удалена');
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<GardenModel>();
    final Widget body;
    if (model.detailId != widget.id || model.detailLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (model.detailError != null) {
      body = ErrorView(
        message: model.detailError!,
        onRetry: () => context.read<GardenModel>().loadDetail(widget.id),
      );
    } else if (model.detailLogs.isEmpty) {
      body = const Center(child: Text('Поливов пока нет'));
    } else {
      body = ListView.builder(
        itemCount: model.detailLogs.length,
        itemBuilder: (context, index) {
          final log = model.detailLogs[index];
          return ListTile(
            key: ValueKey(log.id),
            leading: const Icon(Icons.water_drop_outlined),
            title: Text(formatDate(log.date)),
            subtitle: log.note == null ? null : Text(log.note!),
            trailing: IconButton(
              tooltip: 'Удалить',
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : () => _delete(log.id),
            ),
          );
        },
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Журнал полива')),
      body: body,
      floatingActionButton: model.detailLoading || model.detailError != null
          ? null
          : FloatingActionButton(
              tooltip: 'Отметить полив',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => WateringDialog(plantId: widget.id),
              ),
              child: const Icon(Icons.add),
            ),
    );
  }
}
