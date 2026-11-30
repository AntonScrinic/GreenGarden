import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../data/plant.dart';
import '../data/watering_log.dart';
import '../data/reminder.dart';
import '../data/repositories.dart';
import '../data/file_repository.dart';
import '../data/result.dart';

class GardenModel extends ChangeNotifier {
  GardenModel(
    this.plantsRepository,
    this.wateringRepository,
    this.remindersRepository,
    this.files,
  );
  final PlantRepository plantsRepository;
  final WateringRepository wateringRepository;
  final ReminderRepository remindersRepository;
  final FileRepository files;

  List<Plant> _plants = [];
  List<Plant> _choices = [];
  List<WateringLog> _logs = [];
  List<WateringLog> _detailLogs = [];
  List<Reminder> _reminders = [];
  List<Reminder> _detailReminders = [];
  List<Plant> get plants => List.unmodifiable(_plants);
  List<Plant> get choices => List.unmodifiable(_choices);
  List<WateringLog> get detailLogs => List.unmodifiable(_detailLogs);
  List<Reminder> get reminders => List.unmodifiable(_reminders);
  List<Reminder> get detailReminders => List.unmodifiable(_detailReminders);
  int get activeReminders => _reminders.where((r) => !r.isDone).length;

  bool isLoading = false;
  bool loadingMore = false;
  bool hasMore = false;
  String? error;
  String _search = '';
  int _page = 1;
  int _session = 0;
  int _load = 0;
  int _detailLoad = 0;
  int _remindersLoad = 0;
  bool detailLoading = false;
  String? detailError;
  String? detailRemindersError;
  int? detailId;
  Plant? selectedPlant;
  bool remindersLoading = false;
  String? remindersError;
  bool summaryLoading = false;
  String? summaryError;
  int totalPlants = 0;

  Future<void> load({String? search}) async {
    _search = search ?? _search;
    final generation = ++_load;
    final session = _session;
    isLoading = true;
    loadingMore = false;
    error = null;
    notifyListeners();
    final result = await plantsRepository.fetchAll(search: _search);
    if (session != _session || generation != _load) return;
    switch (result) {
      case Err(:final msg):
        error = msg;
      case Ok(:final value):
        _plants = value;
        _page = 1;
        hasMore = value.length == 20;
        final logs = await wateringRepository.fetchAll();
        if (session != _session || generation != _load) return;
        switch (logs) {
          case Ok(:final value):
            _logs = value;
          case Err(:final msg):
            error = msg;
        }
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (loadingMore || isLoading || !hasMore) return;
    loadingMore = true;
    final generation = _load;
    final session = _session;
    notifyListeners();
    final result = await plantsRepository.fetchAll(
      page: _page + 1,
      search: _search,
    );
    if (session != _session || generation != _load) return;
    switch (result) {
      case Ok(:final value):
        _page++;
        _plants = {
          for (final p in [..._plants, ...value]) p.id: p,
        }.values.toList();
        hasMore = value.length == 20;
      case Err(:final msg):
        error = msg;
    }
    loadingMore = false;
    notifyListeners();
  }

  bool needsWater(Plant plant) {
    final dates =
        _logs
            .where((log) => log.plantId == plant.id)
            .map((log) => log.date)
            .toList()
          ..sort();
    return dates.isEmpty ||
        !DateTime.now().isBefore(
          dates.last.add(Duration(days: plant.wateringIntervalDays)),
        );
  }

  Future<void> loadDetail(int id) async {
    final generation = ++_detailLoad;
    final session = _session;
    detailId = id;
    detailLoading = true;
    detailError = null;
    detailRemindersError = null;
    notifyListeners();
    final plant = await plantsRepository.fetchById(id);
    if (session != _session || generation != _detailLoad) return;
    switch (plant) {
      case Err(:final msg):
        detailError = msg;
      case Ok(:final value):
        selectedPlant = value;
        final logs = await wateringRepository.fetchAll(plantId: id);
        if (session != _session || generation != _detailLoad) return;
        switch (logs) {
          case Ok(:final value):
            _detailLogs = value;
          case Err(:final msg):
            detailError = msg;
        }
        final reminders = await remindersRepository.fetchAll(plantId: id);
        if (session != _session || generation != _detailLoad) return;
        switch (reminders) {
          case Ok(:final value):
            _detailReminders = value;
          case Err(:final msg):
            detailRemindersError = msg;
        }
    }
    detailLoading = false;
    notifyListeners();
  }

  Future<Result<String>> uploadPhoto(XFile photo) => files.upload(photo);

  Future<String?> savePlant(Plant plant) async {
    final session = _session;
    final result = plant.id == 0
        ? await plantsRepository.create(plant)
        : await plantsRepository.update(plant);
    if (session != _session) return 'Сессия завершена';
    switch (result) {
      case Err(:final msg):
        return msg;
      case Ok(:final value):
        if (plant.id == 0) {
          totalPlants++;
          _choices = [value, ..._choices];
        } else {
          _choices = [for (final p in _choices) p.id == value.id ? value : p];
        }
        final matches =
            value.name.toLowerCase().contains(_search.toLowerCase()) ||
            value.species.toLowerCase().contains(_search.toLowerCase());
        if (plant.id == 0) {
          if (matches) _plants = [value, ..._plants];
        } else {
          _plants = [
            for (final p in _plants)
              if (p.id != value.id || matches) p.id == value.id ? value : p,
          ];
        }
        if (detailId == value.id) selectedPlant = value;
        notifyListeners();
        return null;
    }
  }

  Future<String?> deletePlant(int id) async {
    final session = _session;
    switch (await plantsRepository.delete(id)) {
      case Err(:final msg):
        return msg;
      case Ok():
        if (session != _session) return 'Сессия завершена';
        _plants = _plants.where((p) => p.id != id).toList();
        _choices = _choices.where((p) => p.id != id).toList();
        _logs = _logs.where((l) => l.plantId != id).toList();
        _reminders = _reminders.where((r) => r.plantId != id).toList();
        if (totalPlants > 0) totalPlants--;
        selectedPlant = null;
        notifyListeners();
        // Reset the server page boundaries after a deletion shifts them.
        await load();
        return null;
    }
  }

  Future<String?> addWatering(int plantId, String note) async {
    final session = _session;
    switch (await wateringRepository.create(
      WateringLog(
        plantId: plantId,
        date: DateTime.now(),
        note: note.trim().isEmpty ? null : note.trim(),
      ),
    )) {
      case Err(:final msg):
        return msg;
      case Ok(:final value):
        if (session != _session) return 'Сессия завершена';
        _logs = [value, ..._logs];
        if (detailId == plantId) _detailLogs = [value, ..._detailLogs];
        notifyListeners();
        return null;
    }
  }

  Future<String?> deleteWatering(int id) async {
    final session = _session;
    switch (await wateringRepository.delete(id)) {
      case Err(:final msg):
        return msg;
      case Ok():
        if (session != _session) return 'Сессия завершена';
        _logs = _logs.where((l) => l.id != id).toList();
        _detailLogs = _detailLogs.where((l) => l.id != id).toList();
        notifyListeners();
        return null;
    }
  }

  Future<void> loadReminders() async {
    final generation = ++_remindersLoad;
    final session = _session;
    remindersLoading = true;
    remindersError = null;
    notifyListeners();
    final result = await remindersRepository.fetchAll();
    if (session != _session || generation != _remindersLoad) return;
    switch (result) {
      case Err(:final msg):
        remindersError = msg;
      case Ok(:final value):
        _reminders = value;
    }
    if (session != _session || generation != _remindersLoad) return;
    final choices = <Plant>[];
    for (var page = 1; remindersError == null; page++) {
      final result = await plantsRepository.fetchAll(page: page, limit: 100);
      if (session != _session || generation != _remindersLoad) return;
      switch (result) {
        case Err(:final msg):
          remindersError = msg;
        case Ok(:final value):
          choices.addAll(value);
          if (value.length == 100) continue;
      }
      break;
    }
    _choices = choices;
    remindersLoading = false;
    notifyListeners();
  }

  String plantName(int id) {
    for (final p in [..._choices, ..._plants]) {
      if (p.id == id) return p.name;
    }
    return 'Растение №$id';
  }

  Future<String?> saveReminder(Reminder reminder) async {
    final session = _session;
    final result = reminder.id == 0
        ? await remindersRepository.create(reminder)
        : await remindersRepository.update(reminder);
    if (session != _session) return 'Сессия завершена';
    switch (result) {
      case Err(:final msg):
        return msg;
      case Ok(:final value):
        _reminders = reminder.id == 0
            ? [..._reminders, value]
            : [for (final r in _reminders) r.id == value.id ? value : r];
        if (detailId == value.plantId) {
          _detailReminders = reminder.id == 0
              ? [..._detailReminders, value]
              : [
                  for (final r in _detailReminders)
                    r.id == value.id ? value : r,
                ];
        }
        notifyListeners();
        return null;
    }
  }

  Future<String?> deleteReminder(int id) async {
    final session = _session;
    switch (await remindersRepository.delete(id)) {
      case Err(:final msg):
        return msg;
      case Ok():
        if (session != _session) return 'Сессия завершена';
        _reminders = _reminders.where((r) => r.id != id).toList();
        _detailReminders = _detailReminders.where((r) => r.id != id).toList();
        notifyListeners();
        return null;
    }
  }

  Future<void> loadSummary() async {
    final session = _session;
    summaryLoading = true;
    summaryError = null;
    notifyListeners();
    final result = await plantsRepository.count();
    if (session != _session) return;
    switch (result) {
      case Ok(:final value):
        totalPlants = value;
      case Err(:final msg):
        summaryError = msg;
    }
    await loadReminders();
    if (session != _session) return;
    summaryError ??= remindersError;
    summaryLoading = false;
    notifyListeners();
  }

  void clear() {
    _session++;
    _plants = [];
    _choices = [];
    _logs = [];
    _detailLogs = [];
    _reminders = [];
    _detailReminders = [];
    selectedPlant = null;
    detailId = null;
    isLoading = false;
    loadingMore = false;
    hasMore = false;
    detailLoading = false;
    remindersLoading = false;
    summaryLoading = false;
    error = null;
    detailError = null;
    detailRemindersError = null;
    remindersError = null;
    summaryError = null;
    _search = '';
    totalPlants = 0;
    notifyListeners();
  }
}
