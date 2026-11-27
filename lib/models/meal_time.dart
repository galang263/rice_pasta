class MealTime {
  const MealTime({
    required this.id,
    required this.name,
  });

  final int id;
  final String name;

  factory MealTime.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! int) {
      throw const FormatException('ID kategori tidak valid.');
    }
    return MealTime(
      id: id,
      name: (json['name'] ?? '').toString(),
    );
  }
}
