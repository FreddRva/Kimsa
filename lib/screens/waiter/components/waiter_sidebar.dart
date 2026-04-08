import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kimsa/providers/category_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/core/utils/image_utils.dart';
import 'package:kimsa/data/models/category_model.dart';

class WaiterSidebar extends StatelessWidget {
  final String selectedCategory;
  final Function(String) onCategorySelected;
  final Function() onResetPopular;

  const WaiterSidebar({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.onResetPopular,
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
    return Container(
      width: 110,
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.2) : Colors.white.withOpacity(0.7),
        border: Border(
          right: BorderSide(
            color: isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey.withOpacity(0.5),
            width: 1,
          ),
        ),
      ),
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Column(
            children: [
              const SizedBox(height: 48),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withOpacity(0.03) : AppColors.red.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/LogoOriginal.png',
                    width: 42,
                    height: 42,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 56),
              Expanded(
                child: Consumer<CategoryProvider>(
                  builder: (context, provider, _) {
                    final categories = provider.categories.where((c) => c.isActive).toList();
                    return ListView.builder(
                      scrollDirection: Axis.vertical,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      itemCount: categories.length,
                      itemBuilder: (context, i) {
                        final cat = categories[i];
                        return _buildCategoryPill(context, cat, cat.name, isDark);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryPill(BuildContext context, CategoryModel? category, String name, bool isDark) {
    bool isSel = selectedCategory == name;
    
    return GestureDetector(
      onTap: () {
        onCategorySelected(name);
        onResetPopular();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 16, left: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSel 
              ? AppColors.red.withOpacity(isDark ? 0.15 : 0.1) 
              : (isDark ? Colors.white.withOpacity(0.02) : Colors.white),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSel ? AppColors.red : (isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey.withOpacity(0.5)),
            width: isSel ? 2 : 1.5,
          ),
          boxShadow: isSel ? [
            BoxShadow(color: AppColors.red.withOpacity(0.25), blurRadius: 15, offset: const Offset(0, 6))
          ] : [],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: isSel ? AppColors.red.withOpacity(0.1) : (isDark ? Colors.black26 : AppColors.background),
              ),
              clipBehavior: Clip.antiAlias,
              child: (category != null && category.imageUrl != null && category.imageUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: ImageUtils.getOptimizedUrl(category.imageUrl!, width: 100),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Center(child: CircularProgressIndicator(strokeWidth: 1, color: AppColors.red.withOpacity(0.2))),
                      errorWidget: (context, url, err) => Icon(_getCategoryIcon(name), color: isSel ? AppColors.red : (isDark ? Colors.white24 : Colors.black26), size: 22),
                    )
                  : Icon(_getCategoryIcon(name), color: isSel ? AppColors.red : (isDark ? Colors.white24 : Colors.black26), size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              name.toUpperCase(), 
              style: TextStyle(
                color: isSel ? (isDark ? Colors.white : AppColors.headerDark) : (isDark ? Colors.white.withOpacity(0.3) : Colors.black38), 
                fontSize: 9, 
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
