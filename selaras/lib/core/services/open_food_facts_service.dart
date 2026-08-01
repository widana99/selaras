import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../features/nutrition/models/food_models.dart';

class OpenFoodFactsService {
  static const String _baseUrl = 'https://world.openfoodfacts.org/api/v2/product';

  /// Fetch product nutrition facts by barcode from Open Food Facts API
  static Future<FoodItem?> fetchByBarcode(String barcode) async {
    try {
      final cleanBarcode = barcode.trim();
      final url = Uri.parse('$_baseUrl/$cleanBarcode.json');

      final response = await http.get(
        url,
        headers: {
          'User-Agent': 'SelarasApp/1.0 (Android; Indonesian Self-Management)',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 1 && data['product'] != null) {
          final product = data['product'];
          final nutriments = product['nutriments'] ?? {};

          final String name = product['product_name_id'] ??
              product['product_name'] ??
              product['product_name_en'] ??
              'Produk Kemasan ($cleanBarcode)';

          final double calories = (nutriments['energy-kcal_100g'] ??
                  nutriments['energy-kcal_serving'] ??
                  nutriments['energy-kcal'] ??
                  150.0)
              .toDouble();

          final double protein = (nutriments['proteins_100g'] ??
                  nutriments['proteins_serving'] ??
                  0.0)
              .toDouble();

          final double carbs = (nutriments['carbohydrates_100g'] ??
                  nutriments['carbohydrates_serving'] ??
                  0.0)
              .toDouble();

          final double fat = (nutriments['fat_100g'] ??
                  nutriments['fat_serving'] ??
                  0.0)
              .toDouble();

          return FoodItem(
            id: cleanBarcode,
            name: name,
            category: 'Makanan Kemasan',
            caloriesPerServing: calories,
            proteinG: protein,
            carbsG: carbs,
            fatG: fat,
            servingSizeDesc: '100 gram / 1 porsi',
          );
        }
      }
    } catch (_) {}
    return null;
  }
}
