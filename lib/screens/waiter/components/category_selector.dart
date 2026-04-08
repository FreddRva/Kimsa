import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kimsa/providers/category_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/core/utils/image_utils.dart';
import 'package:kimsa/data/models/category_model.dart';

class CategorySelector extends StatelessWidget {
  final String selectedCategory;
  final Function(String) onCategorySelected;
  final Function() onResetPopular;
  final bool isVertical;

  const CategorySelector({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.onResetPopular,
    this.isVertical = false,
  });

  IconData _getCategoryIcon(String iconName) {
    final lower = iconName.toLowerCase();
    if (lower.contains('pizza')) return Icons.local_pizza_rounded;
    if (lower.contains('burger') || lower.contains('hamburguesa')) return Icons.lunch_dining_rounded;
    if (lower.contains('drink') || lower.contains('bebida')) return Icons.local_drink_rounded;
    if (lower.contains('pasta')) return Icons.dinner_dining_rounded;
    return Icons.fastfood_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('waiter');
    
    return Consumer<CategoryProvider>(
      builder: (context, provider, _) {
        final categories = provider.categories.where((c) => c.isActive).toList();
        return ListView.builder(
          scrollDirection: isVertical ? Axis.vertical : Axis.horizontal,
          padding: EdgeInsets.symmetric(
            horizontal: isVertical ? 12 : 16, 
            vertical: isVertical ? 8 : 4
          ),
          itemCount: categories.length,
          itemBuilder: (context, i) {
            final cat = categories[i];
            return _buildCategoryPill(context, cat, cat.name, isDark);
          }
        );
      },
    );
  }

  Widget _buildCategoryPill(BuildContext context, CategoryModel category, String name, bool isDark) {
    bool isSel = selectedCategory == name;
    
    return GestureDetector(
      onTap: () {
        onCategorySelected(name);
        onResetPopular();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        margin: EdgeInsets.only(
          right: isVertical ? 0 : 16, 
          bottom: isVertical ? 16 : 8,
          left: isVertical ? 10 : 0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSel 
              ? AppColors.red.withOpacity(0.15) 
              : Colors.white.withOpacity(0.01),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSel ? AppColors.red : Colors.white.withOpacity(0.08),
            width: 2,
          ),
          boxShadow: isSel ? [
            BoxShadow(color: AppColors.red.withOpacity(0.15), blurRadius: 15, offset: const Offset(0, 4))
          ] : [],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: isSel ? AppColors.red.withOpacity(0.2) : Colors.white.withOpacity(0.03),
                boxShadow: isSel ? [BoxShadow(color: AppColors.red.withOpacity(0.2), blurRadius: 8)] : [],
              ),
              clipBehavior: Clip.antiAlias,
              child: (category.imageUrl != null && category.imageUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: ImageUtils.getOptimizedUrl(category.imageUrl!, width: 100),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Center(child: CircularProgressIndicator(strokeWidth: 1, color: AppColors.red.withOpacity(0.2))),
                      errorWidget: (context, url, err) => Icon(_getCategoryIcon(name), color: isSel ? Colors.white : Colors.white24, size: 24),
                    )
                  : Icon(_getCategoryIcon(name), color: isSel ? Colors.white : Colors.white24, size: 24),
            ),
            const SizedBox(height: 10),
            Text(
              name.toUpperCase(), 
              style: TextStyle(
                color: isSel ? Colors.white : Colors.white.withOpacity(0.35), 
                fontSize: 10, 
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (isSel)
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 4, height: 4,
                decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
              )
          ],
        ),
      ),
    );
  }
}
