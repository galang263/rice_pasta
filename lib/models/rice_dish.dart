class RiceDish {
  const RiceDish({
    required this.id,
    required this.mealTimeId,
    required this.title,
    this.notes,
    this.imageUrl,
    this.originCountry,
    this.sourceMealId,
    this.mealTimeName,
  });

  final int id;
  final int mealTimeId;
  final String title;
  final String? notes;
  final String? imageUrl;
  final String? originCountry;
  final String? sourceMealId;
  final String? mealTimeName;

  factory RiceDish.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final mealTimeId = json['meal_time_id'];
    if (id is! int || mealTimeId is! int) {
      throw const FormatException('Data hidangan tidak valid.');
    }
    final mealTime = json['meal_time'];
    return RiceDish(
      id: id,
      mealTimeId: mealTimeId,
      title: (json['title'] ?? '').toString(),
      notes: json['notes']?.toString(),
      imageUrl: json['image_url']?.toString(),
      originCountry: json['origin_country']?.toString(),
      sourceMealId: json['source_meal_id']?.toString(),
      mealTimeName: mealTime is Map
          ? mealTime['name']?.toString()
          : null,
    );
  }
}
