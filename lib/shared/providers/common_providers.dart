import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../models/category_model.dart';

const List<CategoryModel> defaultCampusCategories = [
  CategoryModel(id: 'cat-elektronik', name: 'Elektronik', iconName: 'devices'),
  CategoryModel(id: 'cat-dokumen', name: 'Dokumen & Kartu', iconName: 'badge'),
  CategoryModel(id: 'cat-aksesori', name: 'Aksesori', iconName: 'watch'),
  CategoryModel(id: 'cat-pakaian', name: 'Pakaian', iconName: 'checkroom'),
  CategoryModel(id: 'cat-tas', name: 'Tas', iconName: 'backpack'),
  CategoryModel(id: 'cat-alattulis', name: 'Alat Tulis', iconName: 'edit'),
  CategoryModel(id: 'cat-kunci', name: 'Kunci', iconName: 'key'),
  CategoryModel(id: 'cat-lainnya', name: 'Lainnya', iconName: 'category'),
];

/// Mengurutkan daftar kategori secara alfabetis, namun selalu menempatkan
/// kategori "Lainnya" di posisi paling belakang.
List<CategoryModel> sortCategoriesWithLainnyaLast(List<CategoryModel> items) {
  final copy = List<CategoryModel>.from(items);
  copy.sort((a, b) {
    final aIsOther = a.name.trim().toLowerCase() == 'lainnya';
    final bIsOther = b.name.trim().toLowerCase() == 'lainnya';
    if (aIsOther && !bIsOther) return 1;
    if (!aIsOther && bIsOther) return -1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
  return copy;
}

final categoriesProvider = FutureProvider<List<CategoryModel>>((ref) async {
  try {
    final client = ref.watch(supabaseClientProvider);
    final response = await client
        .from(AppConstants.tableCategories)
        .select()
        .eq('is_active', true)
        .order('name');

    final list = (response as List)
        .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
        .toList();

    if (list.isNotEmpty) {
      return sortCategoriesWithLainnyaLast(list);
    }
  } catch (_) {
    // Fallback to default campus categories if offline or not seeded
  }

  return sortCategoriesWithLainnyaLast(defaultCampusCategories);
});
