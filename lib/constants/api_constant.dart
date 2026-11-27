import 'package:flutter/foundation.dart';

class ApiConstant {
  ApiConstant._();

  static const String _configuredApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );
  static const String _configuredWebApiBaseUrl = String.fromEnvironment(
    'WEB_API_BASE_URL',
  );

  static String get baseUrlLaravel {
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

  static const String publicApiUrl =
      'https://www.themealdb.com/api/json/v1/1';

  static const String registerPath = 'register';
  static const String loginPath = 'login';
  static const String logoutPath = 'logout';
  static const String userPath = 'user';
  static const String recipesPath = 'recipes';
  static const String favoritesPath = 'favorites';
  static const String mealPlansPath = 'meal-plans';
  static const String mealTimesPath = 'meal-times';
  static const String riceDishesPath = 'rice-dishes';

  static const String publicSearchPath = 'search.php';
  static const String publicLookupPath = 'lookup.php';
  static const String publicRiceQuery = 'rice';
  static const String publicPastaQuery = 'pasta';
  static const List<String> publicPastaSearchTerms = [
    'pasta',
    'spaghetti',
    'macaroni',
    'lasagna',
  ];
}
