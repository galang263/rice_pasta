import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'package:rice_pasta_recipes/models/recipe.dart';
import 'token_store.dart';

// Chrome/local web: http://127.0.0.1:8000/api
// Android Emulator: http://10.0.2.2:8000/api
// HP fisik: gunakan API_BASE_URL; custom web API: gunakan WEB_API_BASE_URL.
const String _configuredApiBaseUrl = String.fromEnvironment('API_BASE_URL');
const String _configuredWebApiBaseUrl = String.fromEnvironment(
  'WEB_API_BASE_URL',
);

String get apiBaseUrl {
  if (kIsWeb) {
    return _configuredWebApiBaseUrl.isNotEmpty
        ? _configuredWebApiBaseUrl
        : 'http://127.0.0.1:8000/api';
  }
  if (_configuredApiBaseUrl.isNotEmpty) return _configuredApiBaseUrl;
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000/api';
  }
  return 'http://127.0.0.1:8000/api';
}

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  final http.Client _client = http.Client();

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(apiBaseUrl);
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

  Future<List<Recipe>> getRecipes({
    String collection = 'all',
    String query = '',
  }) async {
    final params = <String, String>{'collection': collection};
    if (query.trim().isNotEmpty) params['q'] = query.trim();

    final response = await _client
        .get(_uri('recipes', params), headers: await _headers())
        .timeout(const Duration(seconds: 25));
    final data = _decode(response)['data'];
    if (data is! List) return const [];

    return data
        .whereType<Map>()
        .map((item) => Recipe.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<Recipe> getRecipeDetail(String id) async {
    final response = await _client
        .get(_uri('recipes/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 25));
    final data = _decode(response)['data'];
    if (data is! Map) throw Exception('Detail resep tidak ditemukan.');
    return Recipe.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<Recipe>> getFavorites() async {
    final response = await _client
        .get(_uri('favorites'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    final data = _decode(response)['data'];
    if (data is! List) return const [];

    return data
        .whereType<Map>()
        .map((item) => Recipe.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  Future<void> addFavorite(Recipe recipe) async {
    final response = await _client
        .post(
          _uri('favorites'),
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
        .delete(_uri('favorites/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    _decode(response);
  }

  Future<List<Map<String, dynamic>>> getMealPlans(DateTime date) async {
    final response = await _client
        .get(
          _uri('meal-plans', {'date': _formatDate(date)}),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 20));
    final data = _decode(response)['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> addMealPlan({
    required Recipe recipe,
    required DateTime date,
    required String mealType,
  }) async {
    final response = await _client
        .post(
          _uri('meal-plans'),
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
        .delete(_uri('meal-plans/$id'), headers: await _headers())
        .timeout(const Duration(seconds: 20));
    _decode(response);
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
