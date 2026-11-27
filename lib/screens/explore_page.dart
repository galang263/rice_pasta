import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../constants/api_constant.dart';
import '../models/recipe.dart';
import '../routes/app_routing.dart';
import '../services/public_api_service.dart';

enum _ExploreCategory { all, rice, pasta }

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final TextEditingController _searchController = TextEditingController();
  List<Recipe> _recipes = [];
  _ExploreCategory _selectedCategory = _ExploreCategory.all;
  bool _loading = true;
  String? _error;
  int _requestVersion = 0;

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecipes() async {
    final requestVersion = ++_requestVersion;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final query = _searchController.text.trim();
      final service = PublicApiService.instance;
      final List<Recipe> recipes;
      if (query.isNotEmpty) {
        recipes = await service.searchMeals(query: query, collection: 'menu');
      } else {
        recipes = switch (_selectedCategory) {
          _ExploreCategory.all => await service.searchRiceAndPasta(),
          _ExploreCategory.rice => await service.searchMeals(
              query: ApiConstant.publicRiceQuery,
              collection: ApiConstant.publicRiceQuery,
            ),
          _ExploreCategory.pasta => await service.searchPastaMeals(),
        };
      }

      if (!mounted || requestVersion != _requestVersion) return;
      setState(() {
        _recipes = recipes;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _submitSearch() async {
    setState(() => _selectedCategory = _ExploreCategory.all);
    await _loadRecipes();
  }

  Future<void> _selectCategory(_ExploreCategory category) async {
    setState(() {
      _selectedCategory = category;
      _searchController.clear();
    });
    await _loadRecipes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        titleSpacing: 22,
        title: const Row(
          children: [
            Icon(Icons.restaurant_menu, color: appGold, size: 23),
            SizedBox(width: 10),
            Text('Rice & Pasta'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : _loadRecipes,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final columns = constraints.maxWidth >= 1100 ? 3 : 2;

          return RefreshIndicator(
            color: appGold,
            onRefresh: _loadRecipes,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  sliver: SliverToBoxAdapter(child: _heroBanner()),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                  sliver: SliverToBoxAdapter(child: _searchBox()),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  sliver: SliverToBoxAdapter(child: _categoryFilters()),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                  sliver: SliverToBoxAdapter(child: _resultsHeading()),
                ),
                if (_loading && _recipes.isNotEmpty)
                  const SliverToBoxAdapter(
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: appGold,
                      backgroundColor: appSurface,
                    ),
                  ),
                if (_loading && _recipes.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(color: appGold),
                    ),
                  )
                else if (_error != null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _messageState(
                      icon: Icons.cloud_off,
                      title: 'Resep belum bisa dimuat',
                      message: _error!,
                      action: FilledButton.icon(
                        onPressed: _loadRecipes,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ),
                  )
                else if (_recipes.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _messageState(
                      icon: Icons.search_off,
                      title: 'Belum ada menu yang cocok',
                      message:
                          'Coba kata kunci lain, atau pilih Nasi dan Pasta.',
                    ),
                  )
                else if (compact)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _RecipeCard(
                            recipe: _recipes[index],
                            compact: true,
                            onTap: () => _openRecipe(_recipes[index]),
                          ),
                        ),
                        childCount: _recipes.length,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1.5,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _RecipeCard(
                          recipe: _recipes[index],
                          onTap: () => _openRecipe(_recipes[index]),
                        ),
                        childCount: _recipes.length,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _heroBanner() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: const Color(0xFF191919),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.055)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -35,
            top: -72,
            child: Container(
              width: 178,
              height: 178,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: appGold.withValues(alpha: 0.07),
                  width: 1.2,
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RICE & PASTA  /  DISCOVER',
                      style: TextStyle(
                        color: appGold,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Masak sesuatu\nyang istimewa.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        height: 1.08,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Temukan inspirasi nasi dan pasta hari ini.',
                      style: TextStyle(
                        color: appMuted,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: appGold.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: appGold.withValues(alpha: 0.22),
                  ),
                ),
                child: const Icon(
                  Icons.ramen_dining,
                  color: appGold,
                  size: 34,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _searchBox() {
    return Container(
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: TextField(
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _submitSearch(),
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Cari nama menu...',
          hintStyle: const TextStyle(color: appMuted),
          prefixIcon: const Icon(Icons.search, color: appGold),
          suffixIcon: IconButton(
            tooltip: 'Cari resep',
            onPressed: _submitSearch,
            icon: const Icon(Icons.arrow_forward, color: appGold),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
        ),
      ),
    );
  }

  Widget _categoryFilters() {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        _filterChip(
          category: _ExploreCategory.all,
          label: 'Semua menu',
          icon: Icons.grid_view_rounded,
        ),
        _filterChip(
          category: _ExploreCategory.rice,
          label: 'Nasi',
          icon: Icons.rice_bowl_outlined,
        ),
        _filterChip(
          category: _ExploreCategory.pasta,
          label: 'Pasta',
          icon: Icons.dinner_dining_outlined,
        ),
      ],
    );
  }

  Widget _filterChip({
    required _ExploreCategory category,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedCategory == category;
    return FilterChip(
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => _selectCategory(category),
      avatar: Icon(
        icon,
        size: 17,
        color: selected ? Colors.black : appMuted,
      ),
      label: Text(label),
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white,
        fontWeight: FontWeight.w800,
      ),
      backgroundColor: appSurface,
      selectedColor: appGold,
      side: BorderSide(
        color: selected ? appGold : Colors.white.withValues(alpha: 0.08),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );
  }

  Widget _resultsHeading() {
    final title = switch (_selectedCategory) {
      _ExploreCategory.all => 'Hidangan baru',
      _ExploreCategory.rice => 'Menu nasi',
      _ExploreCategory.pasta => 'Menu pasta',
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _searchController.text.trim().isEmpty
                    ? 'Pilihan resep untuk dicoba'
                    : 'Hasil pencarian “${_searchController.text.trim()}”',
                style: const TextStyle(color: appMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        if (!_loading && _recipes.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: appGold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${_recipes.length} menu',
              style: const TextStyle(
                color: appGold,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }

  Widget _messageState({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: appSurface,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(icon, color: appGold, size: 34),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: appMuted, height: 1.4),
            ),
            if (action != null) ...[
              const SizedBox(height: 18),
              action,
            ],
          ],
        ),
      ),
    );
  }

  void _openRecipe(Recipe recipe) {
    Navigator.of(context).pushNamed(
      AppRouting.exploreDetail,
      arguments: recipe,
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({
    required this.recipe,
    required this.onTap,
    this.compact = false,
  });

  final Recipe recipe;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final type = switch (recipe.collection) {
      'rice' => 'NASI',
      'pasta' => 'PASTA',
      _ => 'MENU',
    };
    final imageSize = compact ? 106.0 : 112.0;

    return Material(
      color: const Color(0xFF1B1B1B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.045)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: compact ? 150 : null,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _typeBadge(type),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            recipe.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.public,
                            size: 14,
                            color: appGold,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              recipe.area?.isNotEmpty == true
                                  ? recipe.area!
                                  : recipe.category ?? 'Resep pilihan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: appMuted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: imageSize + 8,
                        height: imageSize + 8,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: appGold.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: appGold.withValues(alpha: 0.3),
                          ),
                        ),
                        child: ClipOval(
                          child: SizedBox(
                            width: imageSize,
                            height: imageSize,
                            child: _recipeImage(),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: appGold,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.black,
                            size: 17,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeBadge(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: appGold.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: appGold,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _recipeImage() {
    final image = recipe.image;
    if (image == null || image.isEmpty) return _imagePlaceholder();
    return Image.network(
      image,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _imagePlaceholder(),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _imagePlaceholder(
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: appGold,
            ),
          ),
        );
      },
    );
  }

  Widget _imagePlaceholder({Widget? child}) {
    return ColoredBox(
      color: const Color(0xFF292723),
      child: Center(
        child: child ??
            const Icon(
              Icons.restaurant,
              size: 36,
              color: appMuted,
            ),
      ),
    );
  }
}
