import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rice_pasta_recipes/models/recipe.dart';
import 'package:rice_pasta_recipes/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Rice & Pasta app shows sign-in screen without a session',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const RicePastaApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('SIGN IN'), findsOneWidget);
  });

  test('TheMealDB meals map ingredients and metadata into recipes', () {
    final recipe = Recipe.fromMealDbJson({
      'idMeal': '123',
      'strMeal': 'Rice bowl',
      'strMealThumb': 'https://example.test/rice.jpg',
      'strCategory': 'Seafood',
      'strArea': 'Spanish',
      'strInstructions': 'Cook the rice.',
      'strIngredient1': 'Rice',
      'strMeasure1': '2 cups',
      'strIngredient2': '  ',
    });

    expect(recipe.id, '123');
    expect(recipe.title, 'Rice bowl');
    expect(recipe.category, 'Seafood');
    expect(recipe.area, 'Spanish');
    expect(recipe.ingredients, hasLength(1));
    expect(recipe.ingredients.single.name, 'Rice');
    expect(recipe.ingredients.single.measure, '2 cups');

    final pastaRecipe = Recipe.fromMealDbJson(
      {'idMeal': '456', 'strMeal': 'Pasta carbonara'},
      collection: 'pasta',
    );
    expect(pastaRecipe.collection, 'pasta');
  });
}
