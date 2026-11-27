import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/recipe.dart';
import '../services/api_service.dart';

class MealPlannerScreen extends StatefulWidget {
  const MealPlannerScreen({super.key});

  @override
  State<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends State<MealPlannerScreen> {
  final ApiService _api = ApiService.instance;
  DateTime _selectedDate = DateTime.now();
  List<Recipe> _recipes = [];
  List<Map<String, dynamic>> _plans = [];
  bool _loading = true;
  bool _recipesLoading = true;
  String? _error;

  static const List<(String, String, IconData)> _slots = [
    ('breakfast', 'Breakfast', Icons.wb_sunny_outlined),
    ('lunch', 'Lunch', Icons.lunch_dining_outlined),
    ('dinner', 'Dinner', Icons.dinner_dining_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _loadRecipes();
    _loadPlans();
  }

  String _prettyDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _loadRecipes() async {
    try {
      final result = await _api.getRecipes(collection: 'all');
      if (!mounted) return;
      setState(() {
        _recipes = result;
        _recipesLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _recipesLoading = false);
    }
  }

  Future<void> _loadPlans() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _api.getMealPlans(_selectedDate);
      if (!mounted) return;
      setState(() {
        _plans = result;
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

  Map<String, dynamic>? _planFor(String type) {
    for (final plan in _plans) {
      if (plan['meal_type']?.toString() == type) return plan;
    }
    return null;
  }

  Future<void> _changeDate(int days) async {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: days));
    });
    await _loadPlans();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: appGold,
            onPrimary: Colors.black,
            surface: appSurface,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(
        () => _selectedDate = DateTime(picked.year, picked.month, picked.day));
    await _loadPlans();
  }

  Future<void> _chooseRecipe(String mealType, String label) async {
    if (_recipesLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Resep masih dimuat. Coba sebentar lagi.')),
      );
      return;
    }
    if (_recipes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Daftar resep belum tersedia. Periksa koneksi API.')),
      );
      return;
    }

    final selected = await showModalBottomSheet<Recipe>(
      context: context,
      isScrollControlled: true,
      backgroundColor: appSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Choose $label recipe',
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  itemCount: _recipes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    final recipe = _recipes[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.all(8),
                      tileColor: appBackground,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 58,
                          height: 58,
                          child: recipe.image == null
                              ? const Icon(Icons.restaurant, color: appMuted)
                              : Image.network(
                                  recipe.image!,
                                  fit: BoxFit.cover,
                                  webHtmlElementStrategy:
                                      WebHtmlElementStrategy.fallback,
                                  errorBuilder: (_, __, ___) =>
                                      const ColoredBox(
                                    color: Color(0xFF30302D),
                                    child:
                                        Icon(Icons.restaurant, color: appMuted),
                                  ),
                                ),
                        ),
                      ),
                      title: Text(recipe.title,
                          maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text(recipe.collection.toUpperCase(),
                          style:
                              const TextStyle(color: appMuted, fontSize: 10)),
                      trailing:
                          const Icon(Icons.add_circle_outline, color: appGold),
                      onTap: () => Navigator.pop(sheetContext, recipe),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null) return;
    try {
      await _api.addMealPlan(
        recipe: selected,
        date: _selectedDate,
        mealType: mealType,
      );
      await _loadPlans();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${selected.title} ditambahkan ke $label.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan jadwal: $error')),
      );
    }
  }

  Future<void> _removePlan(Map<String, dynamic> plan) async {
    try {
      await _api.removeMealPlan(plan['id'].toString());
      await _loadPlans();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus jadwal: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PLAN YOUR MEALS',
                  style: TextStyle(
                      color: appGold,
                      letterSpacing: 1.7,
                      fontSize: 10,
                      fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 7),
                const Text('Meal Planner',
                    style:
                        TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                const SizedBox(height: 5),
                const Text('Make a delicious plan for your day.',
                    style: TextStyle(color: appMuted)),
                const SizedBox(height: 20),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                      color: appSurface,
                      borderRadius: BorderRadius.circular(18)),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => _changeDate(-1),
                        icon: const Icon(Icons.chevron_left, color: appGold),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: _pickDate,
                          child: Column(
                            children: [
                              Text(_prettyDate(_selectedDate),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 3),
                              const Text('Tap to choose date',
                                  style:
                                      TextStyle(color: appMuted, fontSize: 10)),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _changeDate(1),
                        icon: const Icon(Icons.chevron_right, color: appGold),
                      ),
                      IconButton(
                        tooltip: 'Choose date',
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_month, color: appGold),
                      ),
                    ],
                  ),
                ),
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
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, color: appMuted, size: 42),
                    const SizedBox(height: 12),
                    Text(_error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: appMuted)),
                    const SizedBox(height: 12),
                    FilledButton(
                        onPressed: _loadPlans, child: const Text('Try again')),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                for (final slot in _slots)
                  _mealSlot(
                    type: slot.$1,
                    label: slot.$2,
                    icon: slot.$3,
                    plan: _planFor(slot.$1),
                  ),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _mealSlot({
    required String type,
    required String label,
    required IconData icon,
    required Map<String, dynamic>? plan,
  }) {
    final hasPlan = plan != null;
    final image = plan?['meal_thumb']?.toString();
    final name = plan?['meal_name']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.045)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                    color: appGold.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: appGold, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w900)),
              ),
              Text(
                hasPlan ? 'PLANNED' : 'EMPTY',
                style: TextStyle(
                  color: hasPlan ? appGold : appMuted,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          if (hasPlan)
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: image == null || image.isEmpty
                        ? const ColoredBox(
                            color: Color(0xFF30302D),
                            child: Icon(Icons.restaurant, color: appMuted))
                        : Image.network(
                            image,
                            fit: BoxFit.cover,
                            webHtmlElementStrategy:
                                WebHtmlElementStrategy.fallback,
                            errorBuilder: (_, __, ___) => const ColoredBox(
                              color: Color(0xFF30302D),
                              child: Icon(Icons.restaurant, color: appMuted),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, height: 1.2),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove from plan',
                  onPressed: () => _removePlan(plan),
                  icon: const Icon(Icons.delete_outline, color: appMuted),
                ),
              ],
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: appBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.04)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('No recipe planned yet',
                        style: TextStyle(color: appMuted, fontSize: 12)),
                  ),
                  TextButton.icon(
                    onPressed: () => _chooseRecipe(type, label),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Add recipe'),
                    style: TextButton.styleFrom(foregroundColor: appGold),
                  ),
                ],
              ),
            ),
          if (hasPlan)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _chooseRecipe(type, label),
                icon: const Icon(Icons.swap_horiz, size: 17),
                label: const Text('Change recipe'),
                style: TextButton.styleFrom(foregroundColor: appGold),
              ),
            ),
        ],
      ),
    );
  }
}
