import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class ServerSettings {
  const ServerSettings(this.url, this.change);
  final String url;
  final Future<void> Function(String) change;
}

Future<void> showServerSettings(BuildContext context) async {
  final settings = context.read<ServerSettings>();
  final controller = TextEditingController(text: settings.url);
  final form = GlobalKey<FormState>();
  final route = DialogRoute<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Адрес сервера'),
      content: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'IP или URL',
                hintText: '192.168.1.100:8080',
              ),
              validator: (value) => normalizeServer(value ?? '') == null
                  ? 'Введите корректный адрес сервера'
                  : null,
            ),
            const SizedBox(height: 12),
            const Text('При смене сервера потребуется войти заново.'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () {
            if (!form.currentState!.validate()) return;
            Navigator.pop(dialogContext, normalizeServer(controller.text));
          },
          child: const Text('Сохранить'),
        ),
      ],
    ),
  );
  final url = await Navigator.of(context).push(route);
  // Wait until the dialog overlay is gone before replacing its providers.
  await route.completed;
  controller.dispose();
  if (url == null || !context.mounted) return;
  try {
    await settings.change(url);
  } on PlatformException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить адрес сервера')),
      );
    }
  }
}

String? normalizeServer(String value) {
  var text = value.trim();
  if (!text.contains('://')) text = 'http://$text';
  final uri = Uri.tryParse(text);
  if (uri == null ||
      !['http', 'https'].contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      (uri.hasPort && (uri.port < 1 || uri.port > 65535))) {
    return null;
  }
  return uri.replace(path: '').toString();
}
