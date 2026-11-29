class WateringLog {
  final String id;
  final String plantId;
  final DateTime date;
  final String? note;

  const WateringLog({
    required this.id,
    required this.plantId,
    required this.date,
    this.note,
  });

  WateringLog copyWith({
    String? id,
    String? plantId,
    DateTime? date,
    String? note,
  }) {
    return WateringLog(
      id: id ?? this.id,
      plantId: plantId ?? this.plantId,
      date: date ?? this.date,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'plantId': plantId,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory WateringLog.fromJson(Map<String, dynamic> json) => WateringLog(
        id: json['id'] as String,
        plantId: json['plantId'] as String,
        date: DateTime.parse(json['date'] as String),
        note: json['note'] as String?,
      );
}
