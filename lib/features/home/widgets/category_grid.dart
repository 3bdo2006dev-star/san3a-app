import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/models/service_category.dart';
import 'category_tile.dart';

class CategoryGrid extends StatelessWidget {
  const CategoryGrid({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  final List<ServiceCategory> categories;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final double height =
        MediaQuery.textScalerOf(context).scale(AppSizes.categoryTileHeight) +
            AppSpacing.lg;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: categories.length,
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: AppSizes.categoryTileWidth,
        mainAxisExtent: height,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
      ),
      itemBuilder: (BuildContext context, int index) {
        final ServiceCategory category = categories[index];
        return CategoryTile(
          category: category,
          isSelected: category.id == selectedId,
          onTap: () => onSelected(category.id),
        );
      },
    );
  }
}
