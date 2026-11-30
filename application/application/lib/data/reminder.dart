class Reminder {
  const Reminder({
    this.id = 0,
    required this.plantId,
    required this.type,
    required this.dueDate,
    this.isDone = false,
  });
  final int id;
  final int plantId;
  final String type;
  final DateTime dueDate;
  final bool isDone;

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
    id: j['id'] as int,
    plantId: j['plantId'] as int,
    type: j['type'] as String,
    dueDate: DateTime.parse(j['dueDate'] as String),
    isDone: j['isDone'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'plantId': plantId,
    'type': type,
    'dueDate': dueDate.toUtc().toIso8601String(),
    'isDone': isDone,
  };

  Reminder toggle() => Reminder(
    id: id,
    plantId: plantId,
    type: type,
    dueDate: dueDate,
    isDone: !isDone,
  );
}
