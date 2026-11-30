import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/auth_model.dart';
import '../models/garden_model.dart';
import '../widgets/ui_helpers.dart';
import '../widgets/server_settings.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.register = false});
  final bool register;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final error = await context.read<AuthModel>().submit(
      _email.text.trim(),
      _password.text,
      name: widget.register ? _name.text.trim() : null,
    );
    if (!mounted) return;
    if (error != null) {
      showMessage(context, error);
      return;
    }
    final garden = context.read<GardenModel>();
    garden.clear();
    garden.load();
    garden.loadReminders();
    context.go('/plants');
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthModel>().busy;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.register ? 'Регистрация' : 'GreenGarden'),
        actions: [
          IconButton(
            tooltip: 'Адрес сервера',
            onPressed: busy ? null : () => showServerSettings(context),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.register) ...[
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(labelText: 'Имя'),
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.name,
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Введите имя' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    decoration: const InputDecoration(labelText: 'Email'),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        v == null ||
                            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                .hasMatch(v.trim())
                        ? 'Введите корректный email'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    decoration: const InputDecoration(labelText: 'Пароль'),
                    obscureText: true,
                    textInputAction: widget.register
                        ? TextInputAction.next
                        : TextInputAction.done,
                    onFieldSubmitted: busy || widget.register
                        ? null
                        : (_) => _submit(),
                    validator: (v) =>
                        v == null || v.length < 6 ? 'Минимум 6 символов' : null,
                  ),
                  if (widget.register) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirm,
                      decoration: const InputDecoration(
                        labelText: 'Повтор пароля',
                      ),
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: busy ? null : (_) => _submit(),
                      validator: (v) =>
                          v != _password.text ? 'Пароли не совпадают' : null,
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy ? null : _submit,
                    child: Text(
                      busy
                          ? 'Подождите…'
                          : widget.register
                          ? 'Зарегистрироваться'
                          : 'Войти',
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => context.go(
                            widget.register ? '/login' : '/register',
                          ),
                    child: Text(
                      widget.register ? 'Уже есть аккаунт' : 'Создать аккаунт',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
