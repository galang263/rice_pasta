import 'package:flutter/material.dart';

import 'package:rice_pasta_recipes/app_theme.dart';
import 'package:rice_pasta_recipes/models/recipe.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'auth_screen.dart';
import 'meal_planner_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _api = ApiService.instance;
  final TextEditingController _searchController = TextEditingController();

  int _tabIndex = 0;
  String _collection = 'all';
  String _query = '';
  bool _loading = true;
  bool _favoritesLoading = false;
  String? _error;
  List<Recipe> _recipes = [];
  List<Recipe> _favorites = [];

  @override
  void initState() {
    super.initState();
    _loadRecipes();
    _loadFavorites();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await AuthService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (route) => false,
    );
  }

  Future<void> _loadRecipes() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _api.getRecipes(collection: _collection, query: _query);
      if (!mounted) return;
      setState(() {
        _recipes = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _loadFavorites() async {
    setState(() => _favoritesLoading = true);
    try {
      final result = await _api.getFavorites();
      if (!mounted) return;
      setState(() {
        _favorites = result;
        _favoritesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _favoritesLoading = false);
    }
  }

  bool _isFavorite(Recipe recipe) => _favorites.any((item) => item.id == recipe.id);

  Future<void> _toggleFavorite(Recipe recipe) async {
    final wasSaved = _isFavorite(recipe);
    try {
      if (wasSaved) {
        await _api.removeFavorite(recipe.id);
        if (mounted) {
          setState(() => _favorites.removeWhere((item) => item.id == recipe.id));
        }
      } else {
        await _api.addFavorite(recipe);
        if (mounted) {
          setState(() => _favorites.insert(0, recipe));
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(wasSaved ? 'Dihapus dari favorit' : 'Disimpan ke favorit'),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak bisa memperbarui favorit: $error')),
      );
    }
  }

  void _openDetail(Recipe recipe) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RecipeDetailScreen(
          recipe: recipe,
          initiallyFavorite: _isFavorite(recipe),
          onToggleFavorite: _toggleFavorite,
        ),
      ),
    );
  }

  void _chooseCollection(String value) {
    if (_collection == value && _query.isEmpty) return;
    setState(() {
      _collection = value;
      _query = '';
      _searchController.clear();
    });
    _loadRecipes();
  }

  void _submitSearch(String value) {
    setState(() => _query = value.trim());
    _loadRecipes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _tabIndex == 0
            ? _buildHome()
            : _tabIndex == 1
                ? const MealPlannerScreen()
                : _buildFavorites(),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF181817),
        indicatorColor: appGold.withValues(alpha: 0.15),
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) {
          setState(() => _tabIndex = index);
          if (index == 2) _loadFavorites();
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.restaurant_menu_outlined), selectedIcon: Icon(Icons.restaurant_menu), label: 'Discover'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Planner'),
          NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'Saved'),
        ],
      ),
    );
  }

  Widget _buildHome() {
    final featured = _recipes.isNotEmpty ? _recipes.first : null;

    return RefreshIndicator(
      color: appGold,
      onRefresh: () async {
        await _loadRecipes();
        await _loadFavorites();
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('GOOD FOOD, GOOD MOOD', style: _eyebrow()),
                        const SizedBox(height: 7),
                        const Text('What shall we cook?', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.7)),
                      ],
                    ),
                  ),
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(color: appSurface, borderRadius: BorderRadius.circular(16)),
                    child: IconButton(
                      tooltip: 'Logout',
                      onPressed: _logout,
                      icon: const Icon(Icons.logout, color: appGold),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
            sliver: SliverToBoxAdapter(
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: _submitSearch,
                decoration: InputDecoration(
                  hintText: 'Search rice, pasta, ingredients...',
                  prefixIcon: const Icon(Icons.search, color: appMuted),
                  suffixIcon: IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      _submitSearch('');
                    },
                    icon: const Icon(Icons.close, color: appMuted),
                  ),
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 17, 20, 6),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  _categoryChip('All', 'all'),
                  const SizedBox(width: 8),
                  _categoryChip('Rice', 'rice'),
                  const SizedBox(width: 8),
                  _categoryChip('Pasta', 'pasta'),
                ],
              ),
            ),
          ),
          if (_loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator(color: appGold)),
            )
          else if (_error != null)
            SliverFillRemaining(hasScrollBody: false, child: _errorView())
          else if (_recipes.isEmpty)
            SliverFillRemaining(hasScrollBody: false, child: _emptyView())
          else ...[
            if (featured != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeading('Today\'s pick', 'A little inspiration'),
                      const SizedBox(height: 13),
                      _FeaturedRecipe(
                        recipe: featured,
                        onTap: () => _openDetail(featured),
                        isFavorite: _isFavorite(featured),
                        onFavorite: () => _toggleFavorite(featured),
                      ),
                    ],
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 24),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _sectionHeading(
                        _query.isNotEmpty ? 'Search results' : 'Explore recipes',
                        '${_recipes.length} dishes',
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 250,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        scrollDirection: Axis.horizontal,
                        itemCount: _recipes.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 13),
                        itemBuilder: (context, index) {
                          final recipe = _recipes[index];
                          return _RecipeCard(
                            recipe: recipe,
                            isFavorite: _isFavorite(recipe),
                            onTap: () => _openDetail(recipe),
                            onFavorite: () => _toggleFavorite(recipe),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFavorites() {
    if (_favoritesLoading) {
      return const Center(child: CircularProgressIndicator(color: appGold));
    }
    if (_favorites.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bookmark_border, size: 58, color: appMuted),
              const SizedBox(height: 18),
              const Text('No saved recipes yet', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Tap the bookmark on a recipe to keep it here.', textAlign: TextAlign.center, style: TextStyle(color: appMuted)),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => setState(() => _tabIndex = 0),
                style: FilledButton.styleFrom(backgroundColor: appOrange),
                child: const Text('Explore recipes'),
              ),
            ],
          ),
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          sliver: SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('YOUR COLLECTION', style: _eyebrow()),
              const SizedBox(height: 7),
              const Text('Saved recipes', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text('${_favorites.length} recipes saved', style: const TextStyle(color: appMuted)),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index.isOdd) return const SizedBox(height: 12);
                final recipeIndex = index ~/ 2;
                if (recipeIndex >= _favorites.length) return null;
                final recipe = _favorites[recipeIndex];
                return _SavedRecipeTile(
                  recipe: recipe,
                  onTap: () => _openDetail(recipe),
                  onRemove: () => _toggleFavorite(recipe),
                );
              },
              childCount: _favorites.isEmpty ? 0 : _favorites.length * 2 - 1,
            ),
          ),
        ),
      ],
    );
  }

  Widget _categoryChip(String label, String value) {
    final selected = _collection == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => _chooseCollection(value),
      selectedColor: appGold,
      backgroundColor: appSurface,
      labelStyle: TextStyle(color: selected ? Colors.black : Colors.white, fontWeight: FontWeight.w700),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      showCheckmark: false,
    );
  }

  Widget _sectionHeading(String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
        Text(subtitle, style: const TextStyle(fontSize: 11, color: appMuted)),
      ],
    );
  }

  TextStyle _eyebrow() => const TextStyle(fontSize: 10, color: appGold, letterSpacing: 1.7, fontWeight: FontWeight.w800);

  Widget _errorView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off, size: 46, color: appMuted),
            const SizedBox(height: 14),
            const Text('Could not load recipes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(_error ?? '', textAlign: TextAlign.center, style: const TextStyle(color: appMuted)),
            const SizedBox(height: 16),
            FilledButton(onPressed: _loadRecipes, child: const Text('Try again')),
          ]),
        ),
      );

  Widget _emptyView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.dinner_dining_outlined, size: 48, color: appMuted),
            const SizedBox(height: 12),
            const Text('No recipes found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 7),
            const Text('Try another keyword or switch the category.', style: TextStyle(color: appMuted), textAlign: TextAlign.center),
          ]),
        ),
      );
}

class _FeaturedRecipe extends StatelessWidget {
  const _FeaturedRecipe({required this.recipe, required this.onTap, required this.isFavorite, required this.onFavorite});
  final Recipe recipe;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: SizedBox(
          height: 210,
          width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [
            _RecipeImage(url: recipe.image),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: 0.03), Colors.black.withValues(alpha: 0.82)], stops: const [0.25, 1]),
              ),
            ),
            Positioned(top: 13, left: 14, child: _Pill(label: recipe.collection.toUpperCase(), color: appGold)),
            Positioned(
              top: 9,
              right: 9,
              child: _RoundIconButton(icon: isFavorite ? Icons.bookmark : Icons.bookmark_border, onTap: onFavorite),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 17,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(recipe.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.1)),
                const SizedBox(height: 7),
                Text([recipe.area, recipe.category].where((item) => item != null && item.isNotEmpty).join('  •  ').isEmpty ? 'Discover this recipe' : [recipe.area, recipe.category].where((item) => item != null && item.isNotEmpty).join('  •  '), style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe, required this.isFavorite, required this.onTap, required this.onFavorite});
  final Recipe recipe;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 205,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(color: appSurface, borderRadius: BorderRadius.circular(22)),
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 143,
              width: double.infinity,
              child: Stack(fit: StackFit.expand, children: [
                _RecipeImage(url: recipe.image),
                Positioned(top: 9, right: 9, child: _RoundIconButton(icon: isFavorite ? Icons.bookmark : Icons.bookmark_border, onTap: onFavorite)),
                Positioned(left: 10, bottom: 10, child: _Pill(label: recipe.collection.toUpperCase(), color: appGold)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(recipe.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 7),
                Text(recipe.area ?? recipe.category ?? 'Recipe', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: appMuted)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SavedRecipeTile extends StatelessWidget {
  const _SavedRecipeTile({required this.recipe, required this.onTap, required this.onRemove});
  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: appSurface,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(13), child: SizedBox(width: 78, height: 78, child: _RecipeImage(url: recipe.image))),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(recipe.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text(recipe.area ?? recipe.category ?? recipe.collection, style: const TextStyle(color: appMuted, fontSize: 12)),
            ])),
            IconButton(onPressed: onRemove, icon: const Icon(Icons.bookmark, color: appGold)),
          ]),
        ),
      ),
    );
  }
}

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipe, required this.initiallyFavorite, required this.onToggleFavorite});
  final Recipe recipe;
  final bool initiallyFavorite;
  final Future<void> Function(Recipe recipe) onToggleFavorite;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  Recipe? _detail;
  bool _loading = true;
  bool _saved = false;
  String? _error;

  Recipe get _recipe => _detail ?? widget.recipe;

  @override
  void initState() {
    super.initState();
    _saved = widget.initiallyFavorite;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final detail = await ApiService.instance.getRecipeDetail(widget.recipe.id);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _handleFavorite() async {
    await widget.onToggleFavorite(_recipe);
    if (!mounted) return;
    setState(() => _saved = !_saved);
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 310,
            pinned: true,
            backgroundColor: appBackground,
            leading: Padding(
              padding: const EdgeInsets.all(7),
              child: _RoundIconButton(icon: Icons.arrow_back, onTap: () => Navigator.pop(context)),
            ),
            actions: [Padding(padding: const EdgeInsets.only(right: 14, top: 7, bottom: 7), child: _RoundIconButton(icon: _saved ? Icons.bookmark : Icons.bookmark_border, onTap: _handleFavorite))],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(fit: StackFit.expand, children: [
                _RecipeImage(url: recipe.image),
                DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withValues(alpha: 0.12), appBackground], stops: const [0.38, 1]))),
                Positioned(left: 22, right: 22, bottom: 25, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _Pill(label: recipe.collection.toUpperCase(), color: appGold),
                  const SizedBox(height: 12),
                  Text(recipe.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 29, fontWeight: FontWeight.w900, height: 1.08)),
                  const SizedBox(height: 7),
                  Text([recipe.area, recipe.category].where((item) => item != null && item.isNotEmpty).join('  •  '), style: const TextStyle(color: Colors.white70)),
                ])),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 34),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (_loading) const LinearProgressIndicator(color: appGold, minHeight: 2),
                if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text('Detail belum termuat: $_error', style: const TextStyle(color: appMuted))),
                const SizedBox(height: 17),
                Row(children: [
                  _InfoBadge(icon: Icons.restaurant, label: '${recipe.ingredients.length} ingredients'),
                  const SizedBox(width: 9),
                  _InfoBadge(icon: Icons.public, label: recipe.area ?? 'World cuisine'),
                ]),
                const SizedBox(height: 27),
                const Text('Ingredients', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                if (recipe.ingredients.isEmpty)
                  const Text('Ingredient list is not available yet.', style: TextStyle(color: appMuted))
                else
                  ...recipe.ingredients.map((ingredient) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                          decoration: BoxDecoration(color: appSurface, borderRadius: BorderRadius.circular(14)),
                          child: Row(children: [
                            const Icon(Icons.circle, size: 7, color: appGold),
                            const SizedBox(width: 11),
                            Expanded(child: Text(ingredient.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                            Text(ingredient.measure, style: const TextStyle(color: appMuted, fontSize: 12)),
                          ]),
                        ),
                      )),
                const SizedBox(height: 20),
                const Text('How to make it', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                if (recipe.instructions.trim().isEmpty)
                  const Text('Cooking instructions are not available.', style: TextStyle(color: appMuted))
                else
                  ..._instructionSteps(recipe.instructions).asMap().entries.map((entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 13),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            width: 29,
                            height: 29,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: appGold, borderRadius: BorderRadius.circular(10)),
                            child: Text('${entry.key + 1}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(entry.value, style: const TextStyle(color: Colors.white70, height: 1.55))),
                        ]),
                      )),
                if (recipe.source != null && recipe.source!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Recipe source', style: TextStyle(color: appMuted, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  SelectableText(recipe.source!, style: const TextStyle(color: appGold, fontSize: 12)),
                ],
                if (recipe.youtube != null && recipe.youtube!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SelectableText('Video: ${recipe.youtube}', style: const TextStyle(color: appMuted, fontSize: 12)),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _instructionSteps(String instructions) {
    final normalised = instructions.replaceAll('\r', '').trim();
    final byLines = normalised.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty).toList();
    if (byLines.length > 1) return byLines;

    // Sebagian resep TheMealDB menaruh seluruh instruksi dalam satu paragraf.
    final sentences = normalised.split(RegExp(r'(?<=[.!?])\s+')).map((line) => line.trim()).where((line) => line.isNotEmpty).toList();
    return sentences.isEmpty ? [normalised] : sentences;
  }
}

class _RecipeImage extends StatelessWidget {
  const _RecipeImage({this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return Container(color: const Color(0xFF30302D), child: const Center(child: Icon(Icons.restaurant, color: appMuted, size: 38)));
    }
    return Image.network(
      url!,
      fit: BoxFit.cover,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      errorBuilder: (_, __, ___) => Container(color: const Color(0xFF30302D), child: const Center(child: Icon(Icons.restaurant, color: appMuted, size: 38))),
      loadingBuilder: (context, child, progress) => progress == null ? child : Container(color: const Color(0xFF282826), alignment: Alignment.center, child: const CircularProgressIndicator(color: appGold, strokeWidth: 2)),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(30)),
        child: Text(label, style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
      );
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.black.withValues(alpha: 0.58),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 39, height: 39, child: Icon(icon, color: Colors.white, size: 19)),
        ),
      );
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: appSurface, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: appGold, size: 15), const SizedBox(width: 7), Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70))],),
      );
}
