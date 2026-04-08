import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/core/utils/image_utils.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/providers/table_provider.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/data/models/product_model.dart';
import 'package:kimsa/data/models/table_model.dart';
import 'package:kimsa/data/models/order_model.dart';

class WaiterDialogs {
  static Widget _buildGlassDialog(BuildContext context, {required String title, required Widget content}) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('waiter');
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1A1A1A).withOpacity(0.9) : Colors.white.withOpacity(0.9),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: isDark ? Colors.white10 : AppColors.lightGrey),
        ),
        title: Text(title, 
          style: TextStyle(color: isDark ? Colors.white : AppColors.darkGrey, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 2), 
          textAlign: TextAlign.center
        ),
        content: content,
      ),
    );
  }

  static void showVariationDialog(BuildContext context, ProductModel product, Function(ProductModel, {String? variationName, double? variationPrice}) onAdd) {
    final isDark = context.read<ThemeProvider>().isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    
    showDialog(
      context: context,
      builder: (ctx) => _buildGlassDialog(
        context,
        title: 'SELECCIONAR TAMAÑO',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: product.variations.map((v) {
            final name = v['name'] ?? '';
            final price = (v['price'] ?? 0).toDouble();
            return ListTile(
              title: Text(name.toString().toUpperCase(), style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
              trailing: Text('S/ ${price.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w900)),
              onTap: () {
                Navigator.pop(ctx);
                onAdd(product, variationName: name, variationPrice: price);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  static void showNotesDialog(BuildContext context, OrderItem item) {
    final isDark = context.read<ThemeProvider>().isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    final TextEditingController notesController = TextEditingController(text: item.notes);
    
    showDialog(
      context: context,
      builder: (ctx) => _buildGlassDialog(
        context,
        title: 'NOTAS: ${item.productName.toUpperCase()}',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: notesController,
              autofocus: true,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                hintText: 'Ej: Sin cebolla, extra picante...',
                hintStyle: TextStyle(color: textColor.withOpacity(0.2)),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: isDark ? Colors.white10 : AppColors.lightGrey)),
                focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.red)),
              ),
              onSubmitted: (val) {
                context.read<OrderProvider>().updateItemNotes(item.productId, val, oldNotes: item.notes);
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx), 
                  child: Text('CANCELAR', style: TextStyle(color: textColor.withOpacity(0.4)))
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {
                    context.read<OrderProvider>().updateItemNotes(item.productId, notesController.text, oldNotes: item.notes);
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('GUARDAR'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static void showTableSelectionDialog(BuildContext context, TableModel? selectedTable, Function(TableModel) onTableSelected, Function(TableModel) onOccupiedTableOptions) {
    final isDark = context.read<ThemeProvider>().isDarkMode('waiter');
    
    showDialog(
      context: context,
      builder: (ctx) => _buildGlassDialog(
        context,
        title: 'GESTIÓN DE MESAS',
        content: Consumer2<TableProvider, OrderProvider>(
          builder: (context, provider, orderProv, _) {
            if (provider.isLoading) return const Center(child: CircularProgressIndicator(color: AppColors.red));
            final screenWidth = MediaQuery.of(context).size.width;
            return SizedBox(
              width: double.maxFinite,
              height: MediaQuery.of(context).size.height * (screenWidth >= 1000 ? 0.45 : 0.55),
              child: GridView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: screenWidth >= 1200 ? 8 : (screenWidth >= 1000 ? 6 : 3),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.0,
                ),
                itemCount: provider.tables.length,
                itemBuilder: (context, index) {
                  final table = provider.tables[index];
                  final isSelected = selectedTable?.id == table.id;
                  final bool isWaitingPayment = orderProv.activeOrders.any((o) => o.tableId == table.id && o.status == 'waiting_payment');
                  final bool isPreparing = orderProv.activeOrders.any((o) => o.tableId == table.id && (o.status == 'pending' || o.status == 'ready' || o.status == 'delivered'));
                  
                  Color bgColor; Color accentColor; String statusLabel;
                  if (isWaitingPayment) { bgColor = AppColors.red.withOpacity(0.15); accentColor = AppColors.red; statusLabel = 'CUENTA'; }
                  else if (isPreparing) { bgColor = Colors.orange.withOpacity(0.15); accentColor = Colors.orange; statusLabel = 'OCUPADA'; }
                  else { bgColor = AppColors.green.withOpacity(0.1); accentColor = AppColors.green; statusLabel = 'LIBRE'; }
                  if (isSelected) { bgColor = AppColors.red; accentColor = Colors.white; }

                  return GestureDetector(
                    onTap: () {
                      if (isPreparing || isWaitingPayment) { Navigator.pop(ctx); onOccupiedTableOptions(table); }
                      else { onTableSelected(table); Navigator.pop(ctx); }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      decoration: BoxDecoration(
                        color: bgColor, borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: isSelected ? Colors.white24 : accentColor.withOpacity(0.3), width: 1.5),
                        boxShadow: isSelected ? [BoxShadow(color: AppColors.red.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 6))] : [],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.table_restaurant_rounded, color: accentColor, size: 24),
                          const SizedBox(height: 6),
                          Text('${table.tableNumber}', style: TextStyle(color: isSelected ? Colors.white : (isDark ? Colors.white : AppColors.headerDark), fontWeight: FontWeight.w900, fontSize: 18, height: 1)),
                          const SizedBox(height: 4),
                          Text(statusLabel, style: TextStyle(color: isSelected ? Colors.white70 : accentColor.withOpacity(0.8), fontWeight: FontWeight.w900, fontSize: 8, letterSpacing: 1)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  static void showCustomerNameDialog(BuildContext context, String? currentName, Function(String) onConfirm) {
    final isDark = context.read<ThemeProvider>().isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    final controller = TextEditingController(text: currentName);
    String? error;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDs) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.orange.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.shopping_bag_outlined, color: Colors.orange, size: 20)),
              const SizedBox(width: 12),
              Text('PARA LLEVAR', style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: 2)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
                onChanged: (_) { if (error != null) setDs(() => error = null); },
                decoration: InputDecoration(
                  hintText: 'Nombre del cliente',
                  hintStyle: TextStyle(color: textColor.withOpacity(0.2)),
                  filled: true,
                  fillColor: isDark ? Colors.white.withOpacity(0.04) : AppColors.background,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              if (error != null) Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('CANCELAR', style: TextStyle(color: textColor.withOpacity(0.4)))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                final name = controller.text.trim();
                if (name.isEmpty) { setDs(() => error = 'Ingresa el nombre'); return; }
                onConfirm(name); Navigator.pop(ctx);
              },
              child: const Text('CONFIRMAR'),
            ),
          ],
        ),
      ),
    );
  }

  static void showProductDetails(BuildContext context, ProductModel p, Function(ProductModel, {String? variationName, double? variationPrice}) onAdd) {
    final isDark = context.read<ThemeProvider>().isDarkMode('waiter');
    showDialog(
      context: context,
      builder: (ctx) => _buildGlassDialog(
        context,
        title: p.name.toUpperCase(),
        content: Container(
          width: 320, // Reduced width
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.imageUrl.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CachedNetworkImage(imageUrl: ImageUtils.getOptimizedUrl(p.imageUrl, width: 400), fit: BoxFit.cover, height: 110), // Reduced image height
                  ),
                const SizedBox(height: 12),
                Text(p.description, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 12, height: 1.4), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                // Main price for single-price items
                if (p.variations.isEmpty)
                   GestureDetector(
                    onTap: () { Navigator.pop(ctx); onAdd(p); },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(color: AppColors.red.withOpacity(0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.red.withOpacity(0.3))),
                      child: Text('AÑADIR - S/ ${p.price.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w900, fontSize: 14)),
                    ),
                  ),
                if (p.variations.isNotEmpty) ...[
                  ...p.variations.map((v) => GestureDetector(
                    onTap: () { Navigator.pop(ctx); onAdd(p, variationName: v['name'], variationPrice: (v['price'] as num).toDouble()); },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.04) : Colors.black.withOpacity(0.02), borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.red.withOpacity(0.1))),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(v['name'].toString().toUpperCase(), style: TextStyle(color: isDark ? Colors.white : AppColors.headerDark, fontWeight: FontWeight.bold, fontSize: 11)),
                          Text('AÑADIR S/ ${(v['price'] as double).toStringAsFixed(2)}', style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w900, fontSize: 11)),
                        ],
                      ),
                    ),
                  )).toList(),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: 100,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx), 
                    child: Text('CERRAR', style: TextStyle(color: (isDark ? Colors.white : AppColors.darkGrey).withOpacity(0.3), fontWeight: FontWeight.bold, fontSize: 11))
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
