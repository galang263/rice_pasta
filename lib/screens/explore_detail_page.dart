import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/recipe.dart';
import '../services/api_service.dart';
import '../services/public_api_service.dart';
import 'collection_page.dart';

class ExploreDetailPage extends StatefulWidget {
  const ExploreDetailPage({
    super.key,
    required this.recipe,
  });

  final Recipe recipe;

  @override
  State<ExploreDetailPage> createState() => _ExploreDetailPageState();
}

class _ExploreDetailPageState extends State<ExploreDetailPage> {
  Recipe? _detail;
  bool _loading = true;
  String? _error;

  Recipe get _recipe => _detail ?? widget.recipe;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await PublicApiService.instance.getMealDetail(
        widget.recipe.id,
        collection: widget.recipe.collection,
      );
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

  Future<void> _saveToCollection() async {
    try {
      final mealTimes = await ApiService.instance.getMealTimes();
      if (!mounted) return;
      if (mealTimes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Buat kategori di Koleksi Saya sebelum menyimpan.'),
          ),
        );
        return;
      }

      final formData = await showDialog<RiceDishFormData>(
        context: context,
        builder: (_) => RiceDishFormDialog(
          mealTimes: mealTimes,
          recipe: _recipe,
        ),
      );
      if (formData == null) return;

      await ApiService.instance.createRiceDish(
        mealTimeId: formData.mealTimeId,
        title: formData.title,
        notes: formData.notes,
        imageUrl: formData.imageUrl,
        originCountry: formData.originCountry,
        sourceMealId: formData.sourceMealId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resep disimpan ke koleksi.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan resep: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = _recipe;
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        title: const Text('Resep pilihan'),
        actions: [
          IconButton(
            tooltip: 'Simpan ke koleksi',
            onPressed: _saveToCollection,
            icon: const Icon(Icons.bookmark_add_outlined, color: appGold),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: appGold,
        onRefresh: _loadDetail,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 34),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _recipeHeading(recipe),
                    const SizedBox(height: 22),
                    Center(child: _dishImage(recipe)),
                    if (_loading) ...[
                      const SizedBox(height: 20),
                      const LinearProgressIndicator(color: appGold),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      _errorCard(),
                    ],
                    const SizedBox(height: 22),
                    _ingredientsCard(recipe),
                    const SizedBox(height: 14),
                    _instructionsCard(recipe),
                    const SizedBox(height: 18),
                    const Center(
                      child: Text(
                        'Resep dari TheMealDB',
                        style: TextStyle(color: appMuted, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recipeHeading(Recipe recipe) {
    final menuType = switch (recipe.collection) {
      'rice' => 'NASI',
      'pasta' => 'PASTA',
      _ => 'MENU',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InfoChip(
          icon: Icons.restaurant_menu,
          label: menuType,
        ),
        const SizedBox(height: 12),
        Text(
          recipe.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            height: 1.08,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 11),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _InfoChip(
              icon: Icons.public,
              label: recipe.area?.isNotEmpty == true
                  ? recipe.area!
                  : 'Asal tidak tersedia',
            ),
            _InfoChip(
              icon: Icons.category_outlined,
              label: recipe.category?.isNotEmpty == true
                  ? recipe.category!
                  : 'Kategori tidak tersedia',
            ),
          ],
        ),
      ],
    );
  }

  Widget _dishImage(Recipe recipe) {
    final image = recipe.image;
    return Container(
      width: 252,
      height: 252,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF222222),
        border: Border.all(color: appGold.withValues(alpha: 0.23)),
        boxShadow: [
          BoxShadow(
            color: appGold.withValues(alpha: 0.06),
            blurRadius: 28,
            spreadRadius: 4,
          ),
        ],
      ),
      child: ClipOval(
        child: image == null || image.isEmpty
            ? const ColoredBox(
                color: appSurface,
                child: Icon(Icons.restaurant, color: appMuted, size: 50),
              )
            : Image.network(
                image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: appSurface,
                  child: Icon(
                    Icons.restaurant,
                    color: appMuted,
                    size: 50,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _errorCard() {
    return Material(
      color: appSurface,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        leading: const Icon(Icons.cloud_off, color: appOrange),
        title: Text(_error!),
        trailing: IconButton(
          tooltip: 'Coba lagi',
          onPressed: _loadDetail,
          icon: const Icon(Icons.refresh),
        ),
      ),
    );
  }

  Widget _ingredientsCard(Recipe recipe) {
    return _detailCard(
      title: 'Bahan-bahan',
      trailing: '${recipe.ingredients.length} bahan',
      child: recipe.ingredients.isEmpty
          ? const Text(
              'Informasi bahan belum tersedia.',
              style: TextStyle(color: appMuted),
            )
          : SizedBox(
              height: 108,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recipe.ingredients.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final ingredient = recipe.ingredients[index];
                  return Container(
                    width: 112,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: const Color(0xFF252525),
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.eco_outlined,
                          color: appGold,
                          size: 19,
                        ),
                        const Spacer(),
                        Text(
                          ingredient.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          ingredient.measure.isEmpty
                              ? 'Secukupnya'
                              : ingredient.measure,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: appMuted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _instructionsCard(Recipe recipe) {
    final steps = _instructionSteps(recipe.instructions);
    return _detailCard(
      title: 'Cara membuat',
      child: steps.isEmpty
          ? const Text(
              'Instruksi memasak belum tersedia.',
              style: TextStyle(color: appMuted, height: 1.5),
            )
          : Column(
              children: steps.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: appGold.withValues(alpha: 0.13),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${entry.key + 1}',
                          style: const TextStyle(
                            color: appGold,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: const TextStyle(
                            color: Colors.white70,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _detailCard({
    required String title,
    String? trailing,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1B1B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (trailing != null)
                Text(
                  trailing,
                  style: const TextStyle(color: appMuted, fontSize: 12),
                ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  List<String> _instructionSteps(String instructions) {
    if (instructions.trim().isEmpty) return const [];

    return instructions
        .replaceAll('\r', '\n')
        .split(RegExp(r'\n+|(?=\bstep\s*\d+\b)', caseSensitive: false))
        .map(
          (step) => step
              .replaceFirst(
                RegExp(r'^step\s*\d+\s*[:.-]?\s*', caseSensitive: false),
                '',
              )
              .trim(),
        )
        .where((step) => step.isNotEmpty)
        .toList();
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 17, color: appGold),
      label: Text(label),
      backgroundColor: const Color(0xFF222222),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
      labelStyle: const TextStyle(
        color: Colors.white70,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
