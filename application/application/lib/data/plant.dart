class Plant {
  const Plant({
    this.id = 0,
    this.userId = 0,
    required this.name,
    this.species = '',
    this.photoUrl,
    required this.wateringIntervalDays,
  });
  final int id;
  final int userId;
  final String name;
  final String species;
  final String? photoUrl;
  final int wateringIntervalDays;

  factory Plant.fromJson(Map<String, dynamic> j) => Plant(
    id: j['id'] as int,
    userId: j['userId'] as int,
    name: j['name'] as String,
    species: j['species'] as String,
    photoUrl: j['photoUrl'] as String?,
    wateringIntervalDays: j['wateringIntervalDays'] as int,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'species': species,
    'photoUrl': photoUrl,
    'wateringIntervalDays': wateringIntervalDays,
  };
}
