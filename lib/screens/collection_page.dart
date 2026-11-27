import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/meal_time.dart';
import '../models/recipe.dart';
import '../models/rice_dish.dart';
import '../services/api_service.dart';

class CollectionPage extends StatefulWidget {
  const CollectionPage({super.key});

  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _CollectionPageState extends State<CollectionPage> {
  final ApiService _api = ApiService.instance;
  List<MealTime> _mealTimes = [];
  List<RiceDish> _riceDishes = [];
  int? _filterMealTimeId;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final mealTimes = await _api.getMealTimes();
      final riceDishes = await _api.getRiceDishes(
        mealTimeId: _filterMealTimeId,
      );
      if (!mounted) return;
      setState(() {
        _mealTimes = mealTimes;
        _riceDishes = riceDishes;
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

  Future<void> _loadDishes() async {
    try {
      final dishes = await _api.getRiceDishes(
        mealTimeId: _filterMealTimeId,
      );
      if (!mounted) return;
      setState(() => _riceDishes = dishes);
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal memuat hidangan: $error');
    }
  }

  Future<void> _editMealTime([MealTime? mealTime]) async {
    final formKey = GlobalKey<FormState>();
    var enteredName = mealTime?.name ?? '';
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(mealTime == null ? 'Tambah kategori' : 'Edit kategori'),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: mealTime?.name ?? '',
            autofocus: true,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Nama waktu makan'),
            onSaved: (value) => enteredName = value?.trim() ?? '',
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Nama kategori wajib diisi.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              Navigator.pop(dialogContext, enteredName);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (name == null) return;

    try {
      if (mealTime == null) {
        await _api.createMealTime(name);
      } else {
        await _api.updateMealTime(mealTime.id, name);
      }
      await _loadData();
      if (mounted) _showMessage('Kategori berhasil disimpan.');
    } catch (error) {
      if (mounted) _showMessage('Gagal menyimpan kategori: $error');
    }
  }

  Future<void> _deleteMealTime(MealTime mealTime) async {
    final confirmed = await _confirmDelete(
      title: 'Hapus kategori?',
      message:
          'Hidangan yang terkait kategori "${mealTime.name}" juga akan dihapus.',
    );
    if (!confirmed) return;

    try {
      await _api.deleteMealTime(mealTime.id);
      if (_filterMealTimeId == mealTime.id) _filterMealTimeId = null;
      await _loadData();
      if (mounted) _showMessage('Kategori berhasil dihapus.');
    } catch (error) {
      if (mounted) _showMessage('Gagal menghapus kategori: $error');
    }
  }

  Future<void> _editRiceDish([RiceDish? dish, Recipe? recipe]) async {
    if (_mealTimes.isEmpty) {
      _showMessage('Buat kategori waktu makan terlebih dahulu.');
      return;
    }
    final result = await showDialog<RiceDishFormData>(
      context: context,
      builder: (_) => RiceDishFormDialog(
        mealTimes: _mealTimes,
        initialDish: dish,
        recipe: recipe,
      ),
    );
    if (result == null) return;

    try {
      if (dish == null) {
        await _api.createRiceDish(
          mealTimeId: result.mealTimeId,
          title: result.title,
          notes: result.notes,
          imageUrl: result.imageUrl,
          originCountry: result.originCountry,
          sourceMealId: result.sourceMealId,
        );
      } else {
        await _api.updateRiceDish(
          id: dish.id,
          mealTimeId: result.mealTimeId,
          title: result.title,
          notes: result.notes,
          imageUrl: result.imageUrl,
          originCountry: result.originCountry,
          sourceMealId: result.sourceMealId,
        );
      }
      await _loadData();
      if (mounted) _showMessage('Hidangan berhasil disimpan.');
    } catch (error) {
      if (mounted) _showMessage('Gagal menyimpan hidangan: $error');
    }
  }

  Future<void> _deleteRiceDish(RiceDish dish) async {
    final confirmed = await _confirmDelete(
      title: 'Hapus hidangan?',
      message: 'Hidangan "${dish.title}" akan dihapus dari koleksi.',
    );
    if (!confirmed) return;

    try {
      await _api.deleteRiceDish(dish.id);
      await _loadData();
      if (mounted) _showMessage('Hidangan berhasil dihapus.');
    } catch (error) {
      if (mounted) _showMessage('Gagal menghapus hidangan: $error');
    }
  }

  Future<bool> _confirmDelete({
    required String title,
    required String message,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Koleksi Saya'),
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: _loading ? null : _loadData,
              icon: const Icon(Icons.refresh),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Kategori makan'),
              Tab(text: 'Makanan'),
            ],
          ),
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: appGold),
              )
            : _error != null
                ? _errorView()
                : TabBarView(
                    children: [
                      _mealTimeList(),
                      _riceDishList(),
                    ],
                  ),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: appMuted, size: 44),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadData,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mealTimeList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _editMealTime(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah kategori waktu makan'),
            ),
          ),
        ),
        Expanded(
          child: _mealTimes.isEmpty
              ? const Center(
                  child:
                      Text('Belum ada kategori. Tambahkan kategori pertama.'),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  itemCount: _mealTimes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final mealTime = _mealTimes[index];
                    return Card(
                      color: appSurface,
                      child: ListTile(
                        leading: const Icon(
                          Icons.schedule,
                          color: appGold,
                        ),
                        title: Text(mealTime.name),
                        subtitle: const Text('Kategori milik akun ini'),
                        trailing: Wrap(
                          children: [
                            IconButton(
                              tooltip: 'Edit kategori',
                              onPressed: () => _editMealTime(mealTime),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Hapus kategori',
                              onPressed: () => _deleteMealTime(mealTime),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: appOrange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _riceDishList() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            children: [
              DropdownButtonFormField<int>(
                initialValue: _filterMealTimeId ?? -1,
                decoration: const InputDecoration(
                  labelText: 'Filter kategori',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                items: [
                  const DropdownMenuItem(
                    value: -1,
                    child: Text('Semua kategori'),
                  ),
                  ..._mealTimes.map(
                    (mealTime) => DropdownMenuItem(
                      value: mealTime.id,
                      child: Text(
                        mealTime.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(
                    () => _filterMealTimeId =
                        value == null || value == -1 ? null : value,
                  );
                  _loadDishes();
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _mealTimes.isEmpty
                      ? () => _editMealTime()
                      : () => _editRiceDish(),
                  icon: const Icon(Icons.add),
                  label: Text(
                    _mealTimes.isEmpty
                        ? 'Buat kategori makan'
                        : 'Tambah makanan',
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _riceDishes.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.rice_bowl_outlined,
                          color: appGold,
                          size: 42,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _mealTimes.isEmpty
                              ? 'Buat kategori makan dulu, lalu tambahkan makanan ke kategori itu.'
                              : 'Belum ada makanan tersimpan. Tambahkan makanan pertamamu.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: _riceDishes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final dish = _riceDishes[index];
                    return Card(
                      color: appSurface,
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: _dishImage(dish.imageUrl),
                        title: Text(
                          dish.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          [
                            dish.mealTimeName,
                            dish.originCountry,
                            if (dish.notes?.isNotEmpty == true) dish.notes,
                          ].whereType<String>().join(' • '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') _editRiceDish(dish);
                            if (action == 'delete') _deleteRiceDish(dish);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _dishImage(String? imageUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 56,
        height: 56,
        child: imageUrl == null || imageUrl.isEmpty
            ? const ColoredBox(
                color: Color(0xFF30302D),
                child: Icon(Icons.restaurant, color: appMuted),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: Color(0xFF30302D),
                  child: Icon(Icons.restaurant, color: appMuted),
                ),
              ),
      ),
    );
  }
}

class RiceDishFormData {
  const RiceDishFormData({
    required this.mealTimeId,
    required this.title,
    required this.notes,
    required this.imageUrl,
    required this.originCountry,
    required this.sourceMealId,
  });

  final int mealTimeId;
  final String title;
  final String? notes;
  final String? imageUrl;
  final String? originCountry;
  final String? sourceMealId;
}

class RiceDishFormDialog extends StatefulWidget {
  const RiceDishFormDialog({
    super.key,
    required this.mealTimes,
    this.initialDish,
    this.recipe,
  });

  final List<MealTime> mealTimes;
  final RiceDish? initialDish;
  final Recipe? recipe;

  @override
  State<RiceDishFormDialog> createState() => _RiceDishFormDialogState();
}

class _RiceDishFormDialogState extends State<RiceDishFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late final TextEditingController _imageController;
  late final TextEditingController _originController;
  late int? _mealTimeId;

  @override
  void initState() {
    super.initState();
    final dish = widget.initialDish;
    final recipe = widget.recipe;
    _titleController = TextEditingController(
      text: dish?.title ?? recipe?.title ?? '',
    );
    _notesController = TextEditingController(text: dish?.notes ?? '');
    _imageController = TextEditingController(
      text: dish?.imageUrl ?? recipe?.image ?? '',
    );
    _originController = TextEditingController(
      text: dish?.originCountry ?? recipe?.area ?? '',
    );
    final existingId = dish?.mealTimeId;
    _mealTimeId = widget.mealTimes.any((item) => item.id == existingId)
        ? existingId
        : widget.mealTimes.first.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _imageController.dispose();
    _originController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate() || _mealTimeId == null) return;
    Navigator.of(context).pop(
      RiceDishFormData(
        mealTimeId: _mealTimeId!,
        title: _titleController.text.trim(),
        notes: _optionalValue(_notesController.text),
        imageUrl: _optionalValue(_imageController.text),
        originCountry: _optionalValue(_originController.text),
        sourceMealId: widget.recipe?.id ?? widget.initialDish?.sourceMealId,
      ),
    );
  }

  String? _optionalValue(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialDish != null;
    final isFromRecipe = widget.recipe != null;
    return AlertDialog(
      title: Text(
        isEditing
            ? 'Edit hidangan'
            : isFromRecipe
                ? 'Simpan ke koleksi'
                : 'Tambah hidangan',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: _mealTimeId,
                decoration: const InputDecoration(labelText: 'Kategori waktu'),
                items: widget.mealTimes
                    .map(
                      (mealTime) => DropdownMenuItem(
                        value: mealTime.id,
                        child: Text(mealTime.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _mealTimeId = value),
                validator: (value) =>
                    value == null ? 'Pilih kategori waktu makan.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                maxLength: 255,
                decoration: const InputDecoration(labelText: 'Nama hidangan'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama hidangan wajib diisi.'
                    : null,
              ),
              TextFormField(
                controller: _originController,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Asal negara'),
              ),
              TextFormField(
                controller: _imageController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(labelText: 'URL foto'),
                validator: (value) {
                  final url = value?.trim() ?? '';
                  if (url.isEmpty) return null;
                  final uri = Uri.tryParse(url);
                  if (uri == null ||
                      !uri.hasAuthority ||
                      (uri.scheme != 'http' && uri.scheme != 'https')) {
                    return 'Masukkan URL foto yang valid.';
                  }
                  return null;
                },
              ),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                maxLength: 10000,
                decoration: const InputDecoration(labelText: 'Catatan'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
