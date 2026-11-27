import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constant.dart';
import '../models/recipe.dart';

class PublicApiService {
  PublicApiService._();

  static final PublicApiService instance = PublicApiService._();
  final http.Client _client = http.Client();

  Uri _uri(String path, Map<String, String> query) {
    final base = Uri.parse(ApiConstant.publicApiUrl);
    return base.replace(
      path: '${base.path.replaceFirst(RegExp(r'/$'), '')}/$path',
      queryParameters: query,
    );
  }

  Future<List<Recipe>> searchMeals({
    String query = ApiConstant.publicRiceQuery,
    String collection = 'rice',
  }) async {
    final response = await _client
        .get(
          _uri(
            ApiConstant.publicSearchPath,
            {'s': query.trim().isEmpty ? ApiConstant.publicRiceQuery : query.trim()},
          ),
        )
        .timeout(const Duration(seconds: 25));
    final data = _decode(response);
    final meals = data['meals'];
    if (meals == null) return const [];
    if (meals is! List) {
      throw const FormatException('Format daftar resep publik tidak sesuai.');
    }
    return meals.map((meal) {
      if (meal is! Map) {
        throw const FormatException('Data resep publik tidak valid.');
      }
      return Recipe.fromMealDbJson(
        Map<String, dynamic>.from(meal),
        collection: collection,
      );
    }).toList();
  }

  Future<List<Recipe>> searchRiceAndPasta() async {
    final results = await Future.wait([
      searchMeals(
        query: ApiConstant.publicRiceQuery,
        collection: ApiConstant.publicRiceQuery,
      ),
      searchPastaMeals(),
    ]);
    return _uniqueMeals(results);
  }

  Future<List<Recipe>> searchPastaMeals() async {
    final results = await Future.wait(
      ApiConstant.publicPastaSearchTerms.map(
        (query) => searchMeals(
          query: query,
          collection: ApiConstant.publicPastaQuery,
        ),
      ),
    );
    return _uniqueMeals(results);
  }

  List<Recipe> _uniqueMeals(Iterable<List<Recipe>> results) {
    final uniqueMeals = <String, Recipe>{};
    for (final meal in results.expand((meals) => meals)) {
      uniqueMeals.putIfAbsent(meal.id, () => meal);
    }
    return uniqueMeals.values.toList();
  }

  Future<Recipe> getMealDetail(
    String id, {
    String collection = 'rice',
  }) async {
    final response = await _client
        .get(
          _uri(
            ApiConstant.publicLookupPath,
            {'i': id},
          ),
        )
        .timeout(const Duration(seconds: 25));
    final meals = _decode(response)['meals'];
    if (meals is! List || meals.isEmpty || meals.first is! Map) {
      throw Exception('Detail resep tidak ditemukan di API publik.');
    }
    return Recipe.fromMealDbJson(
      Map<String, dynamic>.from(meals.first as Map),
      collection: collection,
    );
  }

  Map<String, dynamic> _decode(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'API publik mengembalikan status ${response.statusCode}.',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Respons API publik tidak valid.');
    }
    return decoded;
  }
}
