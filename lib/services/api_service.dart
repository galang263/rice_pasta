import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constant.dart';
import '../models/meal_time.dart';
import '../models/recipe.dart';
import '../models/rice_dish.dart';
import 'token_store.dart';

String get apiBaseUrl => ApiConstant.baseUrlLaravel;

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  final http.Client _client = http.Client();

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(ApiConstant.baseUrlLaravel);
    return base.replace(
      path: '${base.path.replaceFirst(RegExp(r'/$'), '')}/$path',
      queryParameters: query,
    );
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await TokenStore.getToken();
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _decode(http.Response response) {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception('Respons server tidak valid (${response.statusCode}).');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map && decoded['message'] != null
          ? decoded['message'].toString()
          : 'Server mengembalikan status ${response.statusCode}.';
      throw Exception(message);
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception('Format respons server tidak sesuai.');
    }
    return decoded;
  }

  List<T> _decodeList<T>(
    dynamic data,
    String label,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (data is! List) {
      throw Exception('Format daftar $label dari server tidak sesuai.');
    }
    return data.map((item) {
      if (item is! Map) {
        throw FormatException('Data $label dari server tidak valid.');
      }
      return fromJson(Map<String, dynamic>.from(item));
    }).toList();
  }

  Future<List<Recipe>> getRecipes({
    String collection = 'all',
    String query = '',
  }) async {
    final params = <String, String>{'collection': collection};
    if (query.trim().isNotEmpty) params['q'] = query.trim();

    final response = await _client
        .get(_uri(ApiConstant.recipesPath, params), headers: await _headers())
        .timeout(const Duration(seconds: 25));
    final data = _decode(response)['data'];
    return _decodeList(data, 'resep', Recipe.fromJson);
  }

  Future<Recipe> getRecipeDetail(String id) async {
    final response = await _client
        .get(
          _uri('${ApiConstant.recipesPath}/${Uri.encodeComponent(id)}'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 25));
    final data = _decode(response)['data'];
    if (data is! Map) throw Exception('Detail resep tidak ditemukan.');
    return Recipe.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<Recipe>> getFavorites() async {
    final response = await _client
        .get(_uri(ApiConstant.favoritesPath), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decode(response)['data'];
    return _decodeList(data, 'favorit', Recipe.fromJson);
  }

  Future<void> addFavorite(Recipe recipe) async {
    final response = await _client
        .post(
          _uri(ApiConstant.favoritesPath),
          headers: await _headers(json: true),
          body: jsonEncode({
            'id': recipe.id,
            'title': recipe.title,
            'image': recipe.image,
            'recipe_data': recipe.toJson(),
          }),
        )
        .timeout(const Duration(seconds: 20));
    _decode(response);
  }

  Future<void> removeFavorite(String id) async {
    final response = await _client
        .delete(
          _uri(
            '${ApiConstant.favoritesPath}/${Uri.encodeComponent(id)}',
          ),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    _decode(response);
  }

  Future<List<Map<String, dynamic>>> getMealPlans(DateTime date) async {
    final response = await _client
        .get(
          _uri(          ApiConstant.mealPlansPath, {'date': _formatDate(date)}),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decode(response)['data'];
    return _decodeList(
      data,
      'jadwal makan',
      (item) => item,
    );
  }

  Future<void> addMealPlan({
    required Recipe recipe,
    required DateTime date,
    required String mealType,
  }) async {
    final response = await _client
        .post(
          _uri(ApiConstant.mealPlansPath),
          headers: await _headers(json: true),
          body: jsonEncode({
            'planned_for': _formatDate(date),
            'meal_type': mealType,
            'id': recipe.id,
            'title': recipe.title,
            'image': recipe.image,
            'recipe_data': recipe.toJson(),
          }),
        )
        .timeout(const Duration(seconds: 20));
    _decode(response);
  }

  Future<void> removeMealPlan(String id) async {
    final response = await _client
        .delete(
          _uri(
            '${ApiConstant.mealPlansPath}/${Uri.encodeComponent(id)}',
          ),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    _decode(response);
  }

  Future<List<MealTime>> getMealTimes() async {
    final response = await _client
        .get(_uri(ApiConstant.mealTimesPath), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    return _decodeList(
      _decode(response)['data'],
      'kategori waktu makan',
      MealTime.fromJson,
    );
  }

  Future<MealTime> createMealTime(String name) async {
    final response = await _client
        .post(
          _uri(ApiConstant.mealTimesPath),
          headers: await _headers(json: true),
          body: jsonEncode({'name': name.trim()}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decode(response)['data'];
    if (data is! Map) {
      throw const FormatException('Kategori tidak diterima dari server.');
    }
    return MealTime.fromJson(Map<String, dynamic>.from(data));
  }

  Future<MealTime> updateMealTime(int id, String name) async {
    final response = await _client
        .put(
          _uri('${ApiConstant.mealTimesPath}/$id'),
          headers: await _headers(json: true),
          body: jsonEncode({'name': name.trim()}),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decode(response)['data'];
    if (data is! Map) {
      throw const FormatException('Kategori tidak diterima dari server.');
    }
    return MealTime.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> deleteMealTime(int id) async {
    final response = await _client
        .delete(
          _uri('${ApiConstant.mealTimesPath}/$id'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    _decode(response);
  }

  Future<List<RiceDish>> getRiceDishes({int? mealTimeId}) async {
    final query = mealTimeId == null
        ? null
        : {'meal_time_id': mealTimeId.toString()};
    final response = await _client
        .get(
          _uri(ApiConstant.riceDishesPath, query),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    return _decodeList(
      _decode(response)['data'],
      'hidangan nasi',
      RiceDish.fromJson,
    );
  }

  Future<RiceDish> createRiceDish({
    required int mealTimeId,
    required String title,
    String? notes,
    String? imageUrl,
    String? originCountry,
    String? sourceMealId,
  }) async {
    final response = await _client
        .post(
          _uri(ApiConstant.riceDishesPath),
          headers: await _headers(json: true),
          body: jsonEncode(
            _riceDishPayload(
              mealTimeId: mealTimeId,
              title: title,
              notes: notes,
              imageUrl: imageUrl,
              originCountry: originCountry,
              sourceMealId: sourceMealId,
            ),
          ),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decode(response)['data'];
    if (data is! Map) {
      throw const FormatException('Hidangan tidak diterima dari server.');
    }
    return RiceDish.fromJson(Map<String, dynamic>.from(data));
  }

  Future<RiceDish> updateRiceDish({
    required int id,
    required int mealTimeId,
    required String title,
    String? notes,
    String? imageUrl,
    String? originCountry,
    String? sourceMealId,
  }) async {
    final response = await _client
        .put(
          _uri('${ApiConstant.riceDishesPath}/$id'),
          headers: await _headers(json: true),
          body: jsonEncode(
            _riceDishPayload(
              mealTimeId: mealTimeId,
              title: title,
              notes: notes,
              imageUrl: imageUrl,
              originCountry: originCountry,
              sourceMealId: sourceMealId,
            ),
          ),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decode(response)['data'];
    if (data is! Map) {
      throw const FormatException('Hidangan tidak diterima dari server.');
    }
    return RiceDish.fromJson(Map<String, dynamic>.from(data));
  }

  Future<void> deleteRiceDish(int id) async {
    final response = await _client
        .delete(
          _uri('${ApiConstant.riceDishesPath}/$id'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    _decode(response);
  }

  Map<String, dynamic> _riceDishPayload({
    required int mealTimeId,
    required String title,
    String? notes,
    String? imageUrl,
    String? originCountry,
    String? sourceMealId,
  }) {
    return {
      'meal_time_id': mealTimeId,
      'title': title.trim(),
      'notes': notes?.trim(),
      'image_url': imageUrl,
      'origin_country': originCountry,
      'source_meal_id': sourceMealId,
    };
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
