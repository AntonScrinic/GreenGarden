class WateringLog {
  const WateringLog({
    this.id = 0,
    required this.plantId,
    required this.date,
    this.note,
  });
  final int id;
  final int plantId;
  final DateTime date;
  final String? note;

  factory WateringLog.fromJson(Map<String, dynamic> j) => WateringLog(
    id: j['id'] as int,
    plantId: j['plantId'] as int,
    date: DateTime.parse(j['date'] as String),
    note: j['note'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'plantId': plantId,
    'date': date.toUtc().toIso8601String(),
    'note': note,
  };
}
