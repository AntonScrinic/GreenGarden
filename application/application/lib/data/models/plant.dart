class Plant {
  final String id;
  final String userId;
  final String name;
  final String species;
  final String? photoUrl;
  final int wateringIntervalDays;

  const Plant({
    required this.id,
    required this.userId,
    required this.name,
    required this.species,
    this.photoUrl,
    required this.wateringIntervalDays,
  });

  Plant copyWith({
    String? id,
    String? userId,
    String? name,
    String? species,
    String? photoUrl,
    int? wateringIntervalDays,
  }) {
    return Plant(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      species: species ?? this.species,
      photoUrl: photoUrl ?? this.photoUrl,
      wateringIntervalDays: wateringIntervalDays ?? this.wateringIntervalDays,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'name': name,
        'species': species,
        'photoUrl': photoUrl,
        'wateringIntervalDays': wateringIntervalDays,
      };

  factory Plant.fromJson(Map<String, dynamic> json) => Plant(
        id: json['id'] as String,
        userId: json['userId'] as String,
        name: json['name'] as String,
        species: json['species'] as String,
        photoUrl: json['photoUrl'] as String?,
        wateringIntervalDays: json['wateringIntervalDays'] as int,
      );
}
