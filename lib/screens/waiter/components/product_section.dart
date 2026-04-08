import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/core/utils/image_utils.dart';
import 'package:kimsa/providers/product_provider.dart';
import 'package:kimsa/providers/category_provider.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/data/models/product_model.dart';
import 'package:kimsa/data/models/table_model.dart';
import 'dart:ui';

class ProductSection extends StatelessWidget {
  final bool isDesktop;
  final bool isDark;
  final TableModel? selectedTable;
  final bool isDelivery;
  final String? customerName;
  final bool isPopular;
  final String searchQuery;
  final String selectedCategory;
  final ScrollController gridScrollController;
  final Function() onShowTableSelection;
  final Function() onToggleDeliveryMode;
  final Function() onResetTable;
  final Function() onResetDelivery;
  final Function() onSetPopular;
  final Function(ProductModel, {String? variationName, double? variationPrice}) onAddItem;
  final Function(ProductModel) onShowProductDetails;
  final Function(String) onSearchChanged;

  const ProductSection({
    super.key,
    required this.isDesktop,
    required this.isDark,
    required this.selectedTable,
    required this.isDelivery,
    required this.customerName,
    required this.isPopular,
    required this.searchQuery,
    required this.selectedCategory,
    required this.gridScrollController,
    required this.onShowTableSelection,
    required this.onResetTable,
    required this.onResetDelivery,
    required this.onToggleDeliveryMode,
    required this.onSetPopular,
    required this.onAddItem,
    required this.onShowProductDetails,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    final mesaActive = selectedTable != null;
    final mesaLocked = isDelivery;
    final llevarLocked = mesaActive;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 20),
      child: Column(
        children: [
          const SizedBox(height: 12),
          _buildFilterBar(mesaLocked, mesaActive, llevarLocked, isDark, textColor),
          const SizedBox(height: 24),
          Expanded(child: _buildProductGrid(context)),
        ],
      ),
    );
  }

  Widget _buildFilterBar(bool mesaLocked, bool mesaActive, bool llevarLocked, bool isDark, Color textColor) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            icon: Icons.table_bar,
            label: mesaActive ? 'MESA ${selectedTable!.tableNumber}  ✕' : 'MESA',
            isActive: mesaActive,
            isLocked: mesaLocked,
            color: AppColors.red,
            onTap: mesaActive 
                ? onResetTable 
                : (mesaLocked ? null : onShowTableSelection),
          ),
          const SizedBox(width: 10),
          _buildFilterChip(
            icon: Icons.shopping_bag_outlined,
            label: isDelivery && customerName != null ? '${customerName!.toUpperCase()}  ✕' : 'LLEVAR',
            isActive: isDelivery,
            isLocked: llevarLocked,
            color: Colors.orange,
            onTap: isDelivery 
                ? onResetDelivery 
                : (llevarLocked ? null : onToggleDeliveryMode),
          ),
          const SizedBox(width: 10),
          _buildFilterChip(
            icon: Icons.local_fire_department_rounded,
            label: 'POPULARES',
            isActive: isPopular,
            isLocked: false,
            color: Colors.amber,
            onTap: onSetPopular,
          ),
          if (isDesktop) ...[  
            const SizedBox(width: 40),
            Text(
              isPopular ? 'POPULARES' : selectedCategory.toUpperCase(),
              style: TextStyle(
                color: isDark ? Colors.white.withOpacity(0.04) : AppColors.red.withOpacity(0.06), 
                fontSize: 38, 
                fontWeight: FontWeight.w900
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required IconData icon,
    required String label,
    required bool isActive,
    required bool isLocked,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: isDesktop ? 20 : 14, vertical: 12),
        decoration: BoxDecoration(
          color: isLocked
              ? (isDark ? Colors.white.withOpacity(0.02) : Colors.grey.withOpacity(0.07))
              : (isActive
                  ? color.withOpacity(0.85)
                  : (isDark ? Colors.white.withOpacity(0.05) : Colors.white)),
          borderRadius: BorderRadius.circular(12),
          border: !isActive && !isLocked && !isDark
              ? Border.all(color: AppColors.lightGrey)
              : null,
          boxShadow: isActive && !isLocked ? [BoxShadow(color: color.withOpacity(0.3), blurRadius: 10)] : [],
        ),
        child: Row(children: [
          Icon(icon,
              color: isLocked
                  ? (isDark ? Colors.white12 : Colors.black12)
                  : (isActive || isDark ? Colors.white : AppColors.darkGrey),
              size: 16),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
                color: isLocked
                    ? (isDark ? Colors.white12 : Colors.black12)
                    : (isActive || isDark ? Colors.white : AppColors.darkGrey),
                fontWeight: FontWeight.bold,
                fontSize: 11),
          ),
        ]),
      ),
    );
  }

  Widget _buildProductGrid(BuildContext context) {
    final products = context.watch<ProductProvider>().products;
    final catsProvider = context.watch<CategoryProvider>();
    List<ProductModel> filtered;
    
    if (isPopular) {
      final paidOrders = context.read<OrderProvider>().paidOrders;
      final Map<String, int> productSales = {};
      for (final order in paidOrders) {
        for (final item in order.items) {
          productSales[item.productId] = (productSales[item.productId] ?? 0) + item.quantity;
        }
      }

      filtered = products.where((p) => p.isAvailable && p.name.toLowerCase().contains(searchQuery.toLowerCase())).toList();
      filtered.sort((a, b) {
        final salesA = productSales[a.id] ?? 0;
        final salesB = productSales[b.id] ?? 0;
        return salesB.compareTo(salesA);
      });
      filtered = filtered.take(12).toList();
    } else {
      final activeCat = catsProvider.categories.firstWhere((c) => c.name == selectedCategory, orElse: () => catsProvider.categories.first);
      filtered = products.where((p) => p.categoryId == activeCat.id && p.isAvailable && p.name.toLowerCase().contains(searchQuery.toLowerCase())).toList();
    }

    return GridView.builder(
      controller: gridScrollController,
      padding: const EdgeInsets.only(bottom: 100),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isDesktop ? 3 : 2,
        crossAxisSpacing: isDesktop ? 24 : 16,
        mainAxisSpacing: isDesktop ? 32 : 20,
        childAspectRatio: isDesktop ? 0.68 : 0.58, // El cards as tall to give more space for text
      ),
      itemCount: filtered.length,
      itemBuilder: (context, i) {
        return TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 400 + (i % 6 * 100)),
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 30 * (1 - value)),
              child: child,
            ),
          ),
          child: _buildProductCard(context, filtered[i]),
        );
      },
    );
  }

  Widget _buildProductCard(BuildContext context, ProductModel p) {
    return GestureDetector(
      onTap: () => onShowProductDetails(p),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: Colors.white.withOpacity(0.08), width: 0.5), // Subtle edge glow
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            children: [
              // Full Background Image
              Positioned.fill(
                child: p.imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: ImageUtils.getOptimizedUrl(p.imageUrl, width: 400),
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(color: Colors.white10),
                        errorWidget: (context, url, error) => Image.asset('assets/images/FondoMozo.png', fit: BoxFit.cover, opacity: const AlwaysStoppedAnimation(0.3)),
                      )
                    : Image.asset('assets/images/FondoMozo.png', fit: BoxFit.cover, opacity: const AlwaysStoppedAnimation(0.3)),
              ),
              // Advanced Gradient Overlay
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.1),
                        Colors.black.withOpacity(0.3),
                        Colors.black.withOpacity(0.95), // Deep bottom for legibility
                      ],
                    ),
                  ),
                ),
              ),
              // Glassmorphism Info Section
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), // More compact padding
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3), // Slightly more transparent
                        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            p.name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 0.8),
                          ),
                          if (p.description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              p.description,
                              maxLines: 1, // Reduced to 1 line to save space
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 10, fontWeight: FontWeight.w600, height: 1.2),
                            ),
                          ],
                          const SizedBox(height: 12), // Reduced spacing
                          // Price Actions
                          if (p.variations.isNotEmpty)
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8, runSpacing: 8,
                              children: p.variations.map((v) => _buildPriceCapsule(
                                p, v['name'], (v['price'] as num).toDouble(), 
                                context,
                              )).toList(),
                            )
                          else
                            GestureDetector(
                              onTap: () => onAddItem(p),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [AppColors.red, const Color(0xFF8B0000)],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.red.withOpacity(0.4),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Text(
                                  'S/ ${p.price.toStringAsFixed(2)}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Tiny Popular Badge
              if (isPopular)
                Positioned(
                  top: 12, right: 12,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.amber, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.amber.withOpacity(0.3), blurRadius: 8)]),
                    child: const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriceCapsule(ProductModel p, String label, double price, BuildContext context) {
    return GestureDetector(
      onTap: () => onAddItem(p, variationName: label, variationPrice: price),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.red.withOpacity(0.9),
              const Color(0xFF8B0000), // Darker Red for depth
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5), // High-end border
          boxShadow: [
            BoxShadow(
              color: AppColors.red.withOpacity(0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label.toUpperCase(), style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 0.5)),
            const SizedBox(width: 8),
            Text('S/ ${price.toStringAsFixed(1)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
