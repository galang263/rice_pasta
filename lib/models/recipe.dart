class RecipeIngredient {
  const RecipeIngredient({required this.name, this.measure = ''});

  final String name;
  final String measure;

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) {
    return RecipeIngredient(
      name: (json['name'] ?? '').toString(),
      measure: (json['measure'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'measure': measure};
}

class Recipe {
  const Recipe({
    required this.id,
    required this.title,
    this.image,
    this.category,
    this.area,
    this.collection = 'rice',
    this.instructions = '',
    this.youtube,
    this.source,
    this.tags = const [],
    this.ingredients = const [],
  });

  final String id;
  final String title;
  final String? image;
  final String? category;
  final String? area;
  final String collection;
  final String instructions;
  final String? youtube;
  final String? source;
  final List<String> tags;
  final List<RecipeIngredient> ingredients;

  factory Recipe.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('idMeal') || json.containsKey('strMeal')) {
      return Recipe.fromMealDbJson(json);
    }

    final rawIngredients = json['ingredients'];
    final rawTags = json['tags'];

    return Recipe(
      id: (json['id'] ?? json['idMeal'] ?? '').toString(),
      title: (json['title'] ?? json['strMeal'] ?? 'Untitled recipe').toString(),
      image: (json['image'] ?? json['strMealThumb'])?.toString(),
      category: (json['category'] ?? json['strCategory'])?.toString(),
      area: (json['area'] ?? json['strArea'])?.toString(),
      collection: (json['collection'] ?? 'rice').toString(),
      instructions: (json['instructions'] ?? json['strInstructions'] ?? '').toString(),
      youtube: (json['youtube'] ?? json['strYoutube'])?.toString(),
      source: (json['source'] ?? json['strSource'])?.toString(),
      tags: rawTags is List ? rawTags.map((value) => value.toString()).toList() : const [],
      ingredients: rawIngredients is List
          ? rawIngredients
              .whereType<Map>()
              .map((value) => RecipeIngredient.fromJson(Map<String, dynamic>.from(value)))
              .toList()
          : const [],
    );
  }

  factory Recipe.fromMealDbJson(
    Map<String, dynamic> json, {
    String collection = 'rice',
  }) {
    final ingredients = <RecipeIngredient>[];
    for (var index = 1; index <= 20; index++) {
      final name = (json['strIngredient$index'] ?? '').toString().trim();
      final measure = (json['strMeasure$index'] ?? '').toString().trim();
      if (name.isNotEmpty) {
        ingredients.add(RecipeIngredient(name: name, measure: measure));
      }
    }

    final rawTags = (json['strTags'] ?? '').toString().trim();
    return Recipe(
      id: (json['idMeal'] ?? '').toString(),
      title: (json['strMeal'] ?? 'Untitled recipe').toString(),
      image: json['strMealThumb']?.toString(),
      category: json['strCategory']?.toString(),
      area: json['strArea']?.toString(),
      collection: collection,
      instructions: (json['strInstructions'] ?? '').toString(),
      youtube: json['strYoutube']?.toString(),
      source: json['strSource']?.toString(),
      tags: rawTags.isEmpty ? const [] : rawTags.split(',').map((tag) => tag.trim()).toList(),
      ingredients: ingredients,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'image': image,
        'category': category,
        'area': area,
        'collection': collection,
        'instructions': instructions,
        'youtube': youtube,
        'source': source,
        'tags': tags,
        'ingredients': ingredients.map((item) => item.toJson()).toList(),
      };
}
