import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'data/auth_api.dart';
import 'data/cached_plant_repository.dart';
import 'data/cached_watering_repository.dart';
import 'data/file_repository.dart';
import 'data/http_api.dart';
import 'data/http_plant_repository.dart';
import 'data/http_reminder_repository.dart';
import 'data/http_watering_repository.dart';
import 'data/local/cache_access.dart';
import 'data/local/local_db.dart';
import 'data/token_store.dart';
import 'models/auth_model.dart';
import 'models/garden_model.dart';
import 'router.dart';
import 'widgets/server_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tokens = TokenStore();
  final loggedIn = await tokens.read() != null;
  final savedUrl =
      (await SharedPreferences.getInstance()).getString('backend_url') ??
      apiBase;
  final supportsCache =
      !kIsWeb &&
      {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);
  runApp(
    GreenGardenApp(
      api: HttpApi(savedUrl, tokens),
      loggedIn: loggedIn,
      localDb: supportsCache ? LocalDb() : null,
    ),
  );
}

class GreenGardenApp extends StatefulWidget {
  const GreenGardenApp({
    super.key,
    required this.api,
    this.loggedIn = false,
    this.localDb,
  });
  final HttpApi api;
  final bool loggedIn;
  final LocalDb? localDb;
  @override
  State<GreenGardenApp> createState() => _GreenGardenAppState();
}

class _GreenGardenAppState extends State<GreenGardenApp> {
  late HttpApi _api;
  late final AuthModel _auth;
  late final GardenModel _garden;
  late final GoRouter _router;
  final _cacheStatus = CacheStatus();
  @override
  void initState() {
    super.initState();
    _api = widget.api;
    _auth = AuthModel(AuthApi(_api), loggedIn: widget.loggedIn);
    // The composition root chooses the repositories. Screens only see models.
    final cache = widget.localDb == null
        ? null
        : CacheAccess(
            widget.localDb!,
            widget.api.tokens,
            _api.baseUrl,
            _cacheStatus,
            isActive: () => _api.active,
          );
    final plants = HttpPlantRepository(widget.api);
    final watering = HttpWateringRepository(widget.api);
    _garden = GardenModel(
      cache == null ? plants : CachedPlantRepository(plants, cache),
      cache == null ? watering : CachedWateringRepository(watering, cache),
      HttpReminderRepository(widget.api),
      HttpFileRepository(widget.api),
    );
    _router = createRouter(_auth);
    widget.api.onUnauthorized = () {
      _garden.clear();
      _cacheStatus.setOffline(false);
      _auth.expire();
    };
    if (widget.loggedIn) {
      _garden.load();
      _garden.loadReminders();
    }
  }

  Future<void> _changeServer(String url) async {
    if (url == _api.baseUrl) return;
    _api.active = false;
    try {
      await _api.tokens.clear();
      await (await SharedPreferences.getInstance()).setString(
        'backend_url',
        url,
      );
    } catch (_) {
      _api.active = true;
      rethrow;
    }
    _garden.clear();
    _cacheStatus.setOffline(false);
    _auth.expire();
    if (!mounted) return;
    // Rebuild all server-bound repositories and routes for the new address.
    setState(() => _nextServer = url);
  }

  String? _nextServer;

  @override
  void dispose() {
    widget.api.active = false;
    widget.api.onUnauthorized = null;
    widget.api.client.close();
    _router.dispose();
    if (widget.localDb != null) unawaited(widget.localDb!.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_nextServer != null) {
      return GreenGardenApp(
        key: ValueKey(_nextServer),
        api: HttpApi(_nextServer!, _api.tokens),
        localDb: widget.localDb,
      );
    }
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => _auth),
        ChangeNotifierProvider(create: (_) => _garden),
        ChangeNotifierProvider(create: (_) => _cacheStatus),
        Provider<ServerSettings>.value(
          value: ServerSettings(_api.baseUrl, _changeServer),
        ),
      ],
      child: MaterialApp.router(
        title: 'GreenGarden',
        builder: (context, child) => Column(
          children: [
            if (context.watch<CacheStatus>().offline &&
                context.watch<AuthModel>().loggedIn)
              Material(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: const SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Text(
                      'Нет связи: сохранённые данные. Для изменений нужен сервер.',
                    ),
                  ),
                ),
              ),
            Expanded(child: child!),
          ],
        ),
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
          ),
        ),
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: _router,
      ),
    );
  }
}
