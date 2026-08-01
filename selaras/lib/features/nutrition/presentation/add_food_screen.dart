import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/shared_widgets.dart';
import '../data/nutrition_repository.dart';
import '../models/food_models.dart';

class AddFoodScreen extends StatefulWidget {
  const AddFoodScreen({super.key});

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  final _searchController = TextEditingController();
  String _mealType = 'breakfast';
  double _portionQty = 1.0;
  FoodItem? _selectedFood;
  bool _isSaving = false;
  bool _isLoadingDb = false; // ignore: unused_field — used for loading state in _loadFoodDb

  final List<FoodItem> _fallbackFoodDb = const [
    FoodItem(name: 'Nasi Putih', caloriesPerServing: 204, proteinG: 4.2, carbsG: 44.1, fatG: 0.4, servingSize: '1 piring (150g)'),
    FoodItem(name: 'Nasi Goreng', caloriesPerServing: 330, proteinG: 8.5, carbsG: 45.0, fatG: 12.0, servingSize: '1 piring (200g)'),
    FoodItem(name: 'Ayam Goreng Dada', caloriesPerServing: 260, proteinG: 30.0, carbsG: 0.0, fatG: 15.0, servingSize: '1 potong (100g)'),
    FoodItem(name: 'Telur Dada Goreng', caloriesPerServing: 154, proteinG: 12.6, carbsG: 1.1, fatG: 10.6, servingSize: '1 butir'),
    FoodItem(name: 'Telur Rebus', caloriesPerServing: 78, proteinG: 6.3, carbsG: 0.6, fatG: 5.3, servingSize: '1 butir'),
    FoodItem(name: 'Tempe Goreng', caloriesPerServing: 120, proteinG: 7.0, carbsG: 6.0, fatG: 8.0, servingSize: '1 potong'),
    FoodItem(name: 'Tahu Goreng', caloriesPerServing: 75, proteinG: 5.0, carbsG: 2.0, fatG: 5.5, servingSize: '1 potong'),
    FoodItem(name: 'Mie Instan Goreng', caloriesPerServing: 380, proteinG: 8.0, carbsG: 54.0, fatG: 14.0, servingSize: '1 bungkus'),
  ];

  List<FoodItem> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _loadFoodDb('');
  }

  Future<void> _loadFoodDb(String query) async {
    setState(() => _isLoadingDb = true);
    try {
      final repo = NutritionRepository(Supabase.instance.client);
      final liveFoods = await repo.searchFoodDatabase(query);
      if (!mounted) return;
      setState(() {
        _searchResults = liveFoods.isNotEmpty ? liveFoods : _fallbackFoodDb;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _searchResults = _fallbackFoodDb);
    } finally {
      if (mounted) setState(() => _isLoadingDb = false);
    }
  }

  Future<void> _saveLog() async {
    if (_selectedFood == null) return;

    setState(() => _isSaving = true);

    final log = FoodLog(
      userId: '',
      foodName: '${_selectedFood!.name} (${_portionQty.toStringAsFixed(1)} porsi)',
      calories: _selectedFood!.caloriesPerServing * _portionQty,
      proteinG: _selectedFood!.proteinG * _portionQty,
      carbsG: _selectedFood!.carbsG * _portionQty,
      fatG: _selectedFood!.fatG * _portionQty,
      servingQty: _portionQty,
      mealType: _mealType,
      loggedAt: DateTime.now(),
    );

    try {
      final repo = NutritionRepository(Supabase.instance.client);
      final saved = await repo.addFoodLog(log);
      if (!mounted) return;
      context.pop(saved ?? log);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan catatan makanan: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Tambah Catatan Makanan', style: AppTypography.h3),
      ),
      body: Column(
        children: [
          // Meal Type Selector
          Container(
            color: AppColors.paper,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _MealTypeChip(label: 'Sarapan 🌅', value: 'breakfast', current: _mealType, onTap: (v) => setState(() => _mealType = v)),
                  const SizedBox(width: 8),
                  _MealTypeChip(label: 'Siang ☀️', value: 'lunch', current: _mealType, onTap: (v) => setState(() => _mealType = v)),
                  const SizedBox(width: 8),
                  _MealTypeChip(label: 'Malam 🌙', value: 'dinner', current: _mealType, onTap: (v) => setState(() => _mealType = v)),
                  const SizedBox(width: 8),
                  _MealTypeChip(label: 'Cemilan 🍿', value: 'snack', current: _mealType, onTap: (v) => setState(() => _mealType = v)),
                ],
              ),
            ),
          ),

          // Search Field
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: SelarasTextField(
              controller: _searchController,
              hint: 'Cari makanan Indonesia (Nasi, Ayam, Telur...)...',
              prefixIcon: Icons.search_rounded,
              onChanged: _loadFoodDb,
            ),
          ),

          // Selected Food Summary (if chosen)
          if (_selectedFood != null) ...[
            Container(
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.ochreLight,
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                border: Border.all(color: AppColors.ochre),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_selectedFood!.name, style: AppTypography.bodyBold),
                            Text(_selectedFood!.servingSize ?? '1 porsi', style: AppTypography.caption),
                          ],
                        ),
                      ),
                      Text(
                        '${(_selectedFood!.caloriesPerServing * _portionQty).round()} kcal',
                        style: AppTypography.ledgerMedium.copyWith(color: AppColors.ochre),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Jumlah Porsi:', style: AppTypography.bodySmall),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove_circle_outline, size: 20),
                            onPressed: _portionQty > 0.5
                                ? () => setState(() => _portionQty -= 0.5)
                                : null,
                          ),
                          Text(_portionQty.toStringAsFixed(1), style: AppTypography.ledgerMedium),
                          IconButton(
                            icon: const Icon(Icons.add_circle_outline, size: 20),
                            onPressed: () => setState(() => _portionQty += 0.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Search Results Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Database Makanan Indonesia', style: AppTypography.bodyBold),
                Text('${_searchResults.length} Makanan', style: AppTypography.caption),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Food Database List
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
              itemCount: _searchResults.length,
              separatorBuilder: (ctx, i) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final food = _searchResults[index];
                final isSelected = _selectedFood?.name == food.name;

                return GestureDetector(
                  onTap: () => setState(() => _selectedFood = food),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.ochreLight : AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected ? AppColors.ochre : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(food.name, style: AppTypography.bodyBold),
                              const SizedBox(height: 2),
                              Text(
                                '${food.servingSize} • P:${food.proteinG}g K:${food.carbsG}g L:${food.fatG}g',
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${food.caloriesPerServing.round()} kcal',
                          style: AppTypography.ledgerSmall.copyWith(color: AppColors.ochre),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Action Button
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: ElevatedButton(
              onPressed: (_selectedFood == null || _isSaving) ? null : _saveLog,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.ochre),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Simpan ke Diary Makanan'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MealTypeChip extends StatelessWidget {
  final String label;
  final String value;
  final String current;
  final ValueChanged<String> onTap;

  const _MealTypeChip({
    required this.label,
    required this.value,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == current;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.ochre,
      labelStyle: AppTypography.bodySmall.copyWith(
        color: isSelected ? Colors.white : AppColors.ink,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
      ),
      onSelected: (_) => onTap(value),
    );
  }
}
