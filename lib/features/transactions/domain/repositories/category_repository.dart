import '../entities/category_entity.dart';

abstract interface class CategoryRepository {
  Stream<List<CategoryEntity>> watchCategories({
    CategoryType? type,
    bool includeInactive = false,
  });

  Future<CategoryEntity?> getCategoryById(String id);

  Future<String> createCategory({
    required String name,
    required CategoryType type,
    required String icon,
    required String colorHex,
  });

  Future<void> updateCategory({
    required String id,
    required String name,
    required String icon,
    required String colorHex,
  });

  Future<void> setCategoryActive(String id, bool isActive);

  Future<void> deleteCategoryIfUnused(String id);
}
