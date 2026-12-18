import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../domain/entities/category_entity.dart';
import '../providers/transaction_providers.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(allCategoriesProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelola Kategori'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pengeluaran'),
              Tab(text: 'Pemasukan'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _openCategoryDialog(context, ref),
          child: const Icon(Icons.add_rounded),
        ),
        body: categoriesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Gagal memuat kategori: $err')),
          data: (categories) {
            final expenseCats = categories
                .where((c) => c.type == CategoryType.expense)
                .toList();
            final incomeCats = categories
                .where((c) => c.type == CategoryType.income)
                .toList();

            return TabBarView(
              children: [
                _CategoryList(
                  categories: expenseCats,
                  onEdit: (c) => _openCategoryDialog(context, ref, existing: c),
                  onToggleActive: (c) => _toggleActive(context, ref, c),
                  onDelete: (c) => _deleteCategory(context, ref, c),
                ),
                _CategoryList(
                  categories: incomeCats,
                  onEdit: (c) => _openCategoryDialog(context, ref, existing: c),
                  onToggleActive: (c) => _toggleActive(context, ref, c),
                  onDelete: (c) => _deleteCategory(context, ref, c),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openCategoryDialog(
    BuildContext context,
    WidgetRef ref, {
    CategoryEntity? existing,
  }) async {
    final nameController = TextEditingController(text: existing?.name ?? '');
    var type = existing?.type ?? CategoryType.expense;
    var iconKey = existing?.icon ?? 'restaurant';
    var colorHex = existing?.colorHex ?? IconColorHelper.paletteHexes.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: Text(existing == null ? 'Kategori Baru' : 'Edit Kategori'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama Kategori',
                      ),
                    ),
                    if (existing == null) ...[
                      const SizedBox(height: 12),
                      SegmentedButton<CategoryType>(
                        segments: const [
                          ButtonSegment(
                            value: CategoryType.expense,
                            label: Text('Expense'),
                          ),
                          ButtonSegment(
                            value: CategoryType.income,
                            label: Text('Income'),
                          ),
                        ],
                        selected: {type},
                        onSelectionChanged: (s) =>
                            setState(() => type = s.first),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final hex in IconColorHelper.paletteHexes)
                          GestureDetector(
                            onTap: () => setState(() => colorHex = hex),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: IconColorHelper.parseHex(hex),
                                shape: BoxShape.circle,
                                border: colorHex == hex
                                    ? Border.all(
                                        color: Theme.of(ctx)
                                            .colorScheme
                                            .onSurface,
                                        width: 2,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final entry
                            in IconColorHelper.categoryIcons.entries)
                          IconButton.filledTonal(
                            isSelected: iconKey == entry.key,
                            onPressed: () =>
                                setState(() => iconKey = entry.key),
                            icon: Icon(entry.value, size: 18),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: () async {
                    try {
                      final repo = ref.read(categoryRepositoryProvider);
                      if (existing == null) {
                        await repo.createCategory(
                          name: nameController.text,
                          type: type,
                          icon: iconKey,
                          colorHex: colorHex,
                        );
                      } else {
                        await repo.updateCategory(
                          id: existing.id,
                          name: nameController.text,
                          icon: iconKey,
                          colorHex: colorHex,
                        );
                      }
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    } on AppException catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(e.message)),
                        );
                      }
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      nameController.dispose();
    });
  }

  Future<void> _toggleActive(
    BuildContext context,
    WidgetRef ref,
    CategoryEntity c,
  ) async {
    try {
      await ref
          .read(categoryRepositoryProvider)
          .setCategoryActive(c.id, !c.isActive);
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _deleteCategory(
    BuildContext context,
    WidgetRef ref,
    CategoryEntity c,
  ) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Hapus Kategori?',
      message: 'Kategori "${c.name}" akan dihapus jika belum pernah dipakai.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed) return;

    try {
      await ref.read(categoryRepositoryProvider).deleteCategoryIfUnused(c.id);
    } on AppException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({
    required this.categories,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
  });

  final List<CategoryEntity> categories;
  final ValueChanged<CategoryEntity> onEdit;
  final ValueChanged<CategoryEntity> onToggleActive;
  final ValueChanged<CategoryEntity> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      itemCount: categories.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final c = categories[index];
        final color = IconColorHelper.parseHex(c.colorHex);
        return Opacity(
          opacity: c.isActive ? 1.0 : 0.6,
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(IconColorHelper.categoryIcon(c.icon), color: color),
              ),
              title: Text(c.name),
              subtitle: Text(
                c.isSystem
                    ? 'Kategori Sistem'
                    : (c.isActive ? 'Aktif' : 'Diarsipkan'),
              ),
              trailing: c.isSystem
                  ? null
                  : PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit') onEdit(c);
                        if (v == 'toggle') onToggleActive(c);
                        if (v == 'delete') onDelete(c);
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(
                          value: 'toggle',
                          child: Text(c.isActive ? 'Arsipkan' : 'Aktifkan'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Hapus'),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
