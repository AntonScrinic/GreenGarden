enum ReminderType { watering, fertilizing, repotting, other }

class Reminder {
  final String id;
  final String plantId;
  final ReminderType type;
  final DateTime dueDate;
  final bool isDone;

  const Reminder({
    required this.id,
    required this.plantId,
    required this.type,
    required this.dueDate,
    required this.isDone,
  });

  Reminder copyWith({
    String? id,
    String? plantId,
    ReminderType? type,
    DateTime? dueDate,
    bool? isDone,
  }) {
    return Reminder(
      id: id ?? this.id,
      plantId: plantId ?? this.plantId,
      type: type ?? this.type,
      dueDate: dueDate ?? this.dueDate,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'plantId': plantId,
        'type': type.name,
        'dueDate': dueDate.toIso8601String(),
        'isDone': isDone,
      };

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
        id: json['id'] as String,
        plantId: json['plantId'] as String,
        type: ReminderType.values.byName(json['type'] as String),
        dueDate: DateTime.parse(json['dueDate'] as String),
        isDone: json['isDone'] as bool,
      );
}
