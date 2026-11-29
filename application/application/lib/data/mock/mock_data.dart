import '../models/plant.dart';
import '../models/watering_log.dart';
import '../models/reminder.dart';

const _userId = 'user-1';

final mockPlants = [
  const Plant(
    id: 'plant-1',
    userId: _userId,
    name: 'Монстера',
    species: 'Monstera deliciosa',
    photoUrl: null,
    wateringIntervalDays: 7,
  ),
  const Plant(
    id: 'plant-2',
    userId: _userId,
    name: 'Алоэ',
    species: 'Aloe vera',
    photoUrl: null,
    wateringIntervalDays: 14,
  ),
  const Plant(
    id: 'plant-3',
    userId: _userId,
    name: 'Фикус',
    species: 'Ficus benjamina',
    photoUrl: null,
    wateringIntervalDays: 5,
  ),
  const Plant(
    id: 'plant-4',
    userId: _userId,
    name: 'Орхидея',
    species: 'Phalaenopsis',
    photoUrl: null,
    wateringIntervalDays: 10,
  ),
];

final mockWateringLogs = [
  WateringLog(
    id: 'log-1',
    plantId: 'plant-1',
    date: DateTime.now().subtract(const Duration(days: 3)),
    note: 'Выглядит хорошо',
  ),
  WateringLog(
    id: 'log-2',
    plantId: 'plant-1',
    date: DateTime.now().subtract(const Duration(days: 10)),
    note: null,
  ),
  WateringLog(
    id: 'log-3',
    plantId: 'plant-2',
    date: DateTime.now().subtract(const Duration(days: 20)),
    note: 'Земля была совсем сухой',
  ),
  WateringLog(
    id: 'log-4',
    plantId: 'plant-3',
    date: DateTime.now().subtract(const Duration(days: 2)),
    note: null,
  ),
  // plant-4 не поливали — будет статус «Needs water»
];

final mockReminders = [
  Reminder(
    id: 'rem-1',
    plantId: 'plant-1',
    type: ReminderType.watering,
    dueDate: DateTime.now().add(const Duration(days: 4)),
    isDone: false,
  ),
  Reminder(
    id: 'rem-2',
    plantId: 'plant-2',
    type: ReminderType.fertilizing,
    dueDate: DateTime.now().subtract(const Duration(days: 1)),
    isDone: false,
  ),
  Reminder(
    id: 'rem-3',
    plantId: 'plant-3',
    type: ReminderType.watering,
    dueDate: DateTime.now().add(const Duration(days: 3)),
    isDone: true,
  ),
  Reminder(
    id: 'rem-4',
    plantId: 'plant-4',
    type: ReminderType.repotting,
    dueDate: DateTime.now().add(const Duration(days: 14)),
    isDone: false,
  ),
];
