import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/auth_model.dart';
import '../models/garden_model.dart';
import '../widgets/error_view.dart';
import '../widgets/ui_helpers.dart';
import '../widgets/server_settings.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  void _load() {
    context.read<AuthModel>().loadProfile();
    context.read<GardenModel>().loadSummary();
  }

  Future<void> _logout() async {
    if (!await confirm(context, 'Выйти из аккаунта?') || !mounted) return;
    setState(() => _busy = true);
    final error = await context.read<AuthModel>().logout();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      showMessage(context, error);
      return;
    }
    context.read<GardenModel>().clear();
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthModel>();
    final garden = context.watch<GardenModel>();
    final Widget body;
    if (auth.loadingProfile ||
        garden.summaryLoading ||
        auth.user == null && auth.profileError == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (auth.profileError != null || garden.summaryError != null) {
      body = ErrorView(
        message: auth.profileError ?? garden.summaryError!,
        onRetry: _load,
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Icon(Icons.person_outline, size: 48),
          const SizedBox(height: 16),
          Text(
            auth.user!['name'] as String,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(auth.user!['email'] as String, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          ListTile(
            title: const Text('Всего растений'),
            trailing: Text('${garden.totalPlants}'),
          ),
          ListTile(
            title: const Text('Активных напоминаний'),
            trailing: Text('${garden.activeReminders}'),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Профиль'),
        actions: [
          IconButton(
            tooltip: 'Адрес сервера',
            onPressed: () => showServerSettings(context),
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            tooltip: 'Обновить',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: body),
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              onPressed: _busy ? null : _logout,
              icon: const Icon(Icons.logout),
              label: const Text('Выйти'),
            ),
          ),
        ],
      ),
    );
  }
}
