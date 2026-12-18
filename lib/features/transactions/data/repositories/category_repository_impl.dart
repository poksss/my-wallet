import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/app_exception.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/repositories/category_repository.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  const CategoryRepositoryImpl(this._db);

  final AppDatabase _db;

  CategoryEntity _mapRow(CategoryRow row) {
    return CategoryEntity(
      id: row.id,
      name: row.name,
      type: CategoryType.fromDb(row.type),
      icon: row.icon,
      colorHex: row.colorHex,
      isSystem: row.isSystem,
      isActive: row.isActive,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  @override
  Stream<List<CategoryEntity>> watchCategories({
    CategoryType? type,
    bool includeInactive = false,
  }) {
    final query = _db.select(_db.categories);
    if (type != null) {
      query.where((c) => c.type.equals(type.dbValue));
    }
    if (!includeInactive) {
      query.where((c) => c.isActive.equals(true));
    }
    query.orderBy([
      (c) => OrderingTerm.desc(c.isActive),
      (c) => OrderingTerm.asc(c.sortOrder),
      (c) => OrderingTerm.asc(c.name),
    ]);
    return query.watch().map((rows) => rows.map(_mapRow).toList());
  }

  @override
  Future<CategoryEntity?> getCategoryById(String id) async {
    final row = await (_db.select(_db.categories)
          ..where((c) => c.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  @override
  Future<String> createCategory({
    required String name,
    required CategoryType type,
    required String icon,
    required String colorHex,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Nama kategori wajib diisi.');
    }

    final id = AppConstants.generateId();
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    try {
      await _db.into(_db.categories).insert(
            CategoriesCompanion.insert(
              id: id,
              name: trimmed,
              type: type.dbValue,
              icon: Value(icon),
              colorHex: Value(colorHex),
              sortOrder: const Value(50),
              createdAt: now,
              updatedAt: now,
            ),
          );
      return id;
    } catch (e) {
      if (e.toString().contains('UNIQUE')) {
        throw const ValidationException('Nama kategori sudah ada pada jenis ini.');
      }
      rethrow;
    }
  }

  @override
  Future<void> updateCategory({
    required String id,
    required String name,
    required String icon,
    required String colorHex,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Nama kategori wajib diisi.');
    }
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    try {
      await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(
          name: Value(trimmed),
          icon: Value(icon),
          colorHex: Value(colorHex),
          updatedAt: Value(now),
        ),
      );
    } catch (e) {
      if (e.toString().contains('UNIQUE')) {
        throw const ValidationException('Nama kategori sudah ada pada jenis ini.');
      }
      rethrow;
    }
  }

  @override
  Future<void> setCategoryActive(String id, bool isActive) async {
    final cat = await getCategoryById(id);
    if (cat == null) throw const NotFoundException('Kategori tidak ditemukan.');
    if (cat.isSystem && !isActive) {
      throw const ValidationException('Kategori sistem tidak dapat dinonaktifkan.');
    }
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        isActive: Value(isActive),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<void> deleteCategoryIfUnused(String id) async {
    final cat = await getCategoryById(id);
    if (cat == null) throw const NotFoundException('Kategori tidak ditemukan.');
    if (cat.isSystem) {
      throw const ValidationException('Kategori sistem tidak dapat dihapus.');
    }
    try {
      await (_db.delete(_db.categories)..where((c) => c.id.equals(id))).go();
    } catch (e) {
      throw DatabaseIntegrityException(
        'Kategori masih dipakai pada transaksi atau anggaran. Silakan arsipkan kategori ini.',
        e,
      );
    }
  }
}
