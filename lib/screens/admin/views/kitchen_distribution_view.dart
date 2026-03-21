import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/product_provider.dart';
import '../../../providers/theme_provider.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../core/app_colors.dart';

class KitchenDistributionView extends StatefulWidget {
  final bool isMobile;
  const KitchenDistributionView({super.key, required this.isMobile});

  @override
  State<KitchenDistributionView> createState() => _KitchenDistributionViewState();
}

class _KitchenDistributionViewState extends State<KitchenDistributionView> {
  String? _expandedCategoryId;

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;

    final categoryProvider = context.watch<CategoryProvider>();
    final productProvider = context.watch<ProductProvider>();

    if (categoryProvider.isLoading || productProvider.isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.green));
    }

    final categories = categoryProvider.categories;

    return Container(
      margin: EdgeInsets.all(widget.isMobile ? 16 : 32),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 30, offset: const Offset(0, 15))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Enhanced Header
              Padding(
                padding: const EdgeInsets.all(32),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Distribución de Cocina', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: textColor, letterSpacing: -0.5)),
                          Text('Cruza categorías y platos con sus estaciones de impresión', style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.5), fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.green.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 6, height: 6, decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.green)),
                          const SizedBox(width: 8),
                          const Text('AUTO-GUARDADO', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Divider(height: 1, color: borderColor),

              // Desktop Header
              if (!widget.isMobile)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02),
                  child: Row(
                    children: [
                      _headerLabel('CATEGORÍA / PRODUCTO', 4, textColor),
                      _headerLabel('ESTACIÓN DE TRABAJO', 3, textColor),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),

              if (!widget.isMobile) Divider(height: 1, color: borderColor),

              // Main List
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  physics: const BouncingScrollPhysics(),
                  itemCount: categories.length,
                  separatorBuilder: (context, index) => Divider(height: 1, color: borderColor.withOpacity(0.3)),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final products = productProvider.getProductsByCategory(category.id);
                    final isExpanded = _expandedCategoryId == category.id;

                    return Column(
                      children: [
                        _buildCategoryRow(category, isExpanded, isDark, textColor, borderColor),
                        if (isExpanded)
                          ...products.map((p) => _buildProductRow(p, isDark, textColor, borderColor)),
                      ],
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

  Widget _headerLabel(String label, int flex, Color textColor) => Expanded(
    flex: flex,
    child: Text(label, style: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1.5))
  );

  Widget _buildCategoryRow(CategoryModel category, bool isExpanded, bool isDark, Color textColor, Color borderColor) {
    return InkWell(
      onTap: () => setState(() => _expandedCategoryId = isExpanded ? null : category.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        color: isExpanded ? (isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.02)) : Colors.transparent,
        child: Row(
          children: [
            AnimatedRotation(
              duration: const Duration(milliseconds: 200),
              turns: isExpanded ? 0.25 : 0,
              child: Icon(Icons.chevron_right_rounded, color: AppColors.green, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 4,
              child: Text(category.name.toUpperCase(), 
                style: TextStyle(fontWeight: FontWeight.w900, color: textColor, letterSpacing: 1, fontSize: 13)),
            ),
            Expanded(
              flex: 3,
              child: Container(
                alignment: Alignment.centerLeft,
                child: _buildStationToggle(
                  currentStation: category.station,
                  onChanged: (newStation) => _updateCategoryStation(category, newStation),
                  isCategory: true,
                  isDark: isDark,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildProductRow(ProductModel product, bool isDark, Color textColor, Color borderColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.01) : Colors.black.withOpacity(0.01),
        border: Border(bottom: BorderSide(color: borderColor.withOpacity(0.5))),
      ),
      child: Row(
        children: [
          const SizedBox(width: 40),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name, style: TextStyle(color: textColor.withOpacity(0.7), fontSize: 13, fontWeight: FontWeight.w600)),
                if (product.description.isNotEmpty)
                  Text(
                    product.description,
                    style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildStationToggle(
                  currentStation: product.station,
                  onChanged: (newStation) => _updateProductStation(product, newStation, product.components),
                  isCategory: false,
                  isDark: isDark,
                ),
                const SizedBox(width: 12),
                Tooltip(
                  message: 'Dividir plato entre cocinas',
                  child: IconButton(
                    icon: Icon(
                      Icons.call_split_rounded, 
                      size: 20, 
                      color: product.components.isNotEmpty ? AppColors.green : textColor.withOpacity(0.3)
                    ),
                    onPressed: () => _showSplitDialog(product, isDark, textColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 32),
        ],
      ),
    );
  }

  Widget _buildStationToggle({required String currentStation, required Function(String) onChanged, required bool isCategory, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isCategory) ...[
            _buildToggleButton(
              label: 'HEREDAR',
              isSelected: currentStation == '0',
              onTap: () => onChanged('0'),
              activeColor: AppColors.grey,
              isDark: isDark,
            ),
            const SizedBox(width: 4),
          ],
          _buildToggleButton(
            label: 'C1',
            isSelected: currentStation == '1',
            onTap: () => onChanged('1'),
            activeColor: AppColors.red,
            isDark: isDark,
          ),
          const SizedBox(width: 4),
          _buildToggleButton(
            label: 'C2',
            isSelected: currentStation == '2',
            onTap: () => onChanged('2'),
            activeColor: AppColors.green,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton({required String label, required bool isSelected, required VoidCallback onTap, required Color activeColor, required bool isDark}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected ? [BoxShadow(color: activeColor.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))] : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : (isDark ? Colors.white.withOpacity(0.4) : Colors.black.withOpacity(0.4)),
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  void _updateCategoryStation(CategoryModel category, String newStation) async {
    final updatedCategory = CategoryModel(
      id: category.id,
      name: category.name,
      iconName: category.iconName,
      imageUrl: category.imageUrl,
      isActive: category.isActive,
      sortOrder: category.sortOrder,
      station: newStation,
    );
    await context.read<CategoryProvider>().updateCategory(updatedCategory);
  }

  void _updateProductStation(ProductModel product, String newStation, List<Map<String, dynamic>> components) async {
    final updatedProduct = ProductModel(
      id: product.id,
      name: product.name,
      description: product.description,
      categoryId: product.categoryId,
      price: product.price,
      variations: product.variations,
      imageUrl: product.imageUrl,
      isAvailable: product.isAvailable,
      sortOrder: product.sortOrder,
      station: newStation,
      components: components,
    );
    await context.read<ProductProvider>().updateProduct(updatedProduct);
  }

  void _showSplitDialog(ProductModel product, bool isDark, Color textColor) {
    List<Map<String, dynamic>> tempComponents = List.from(product.components);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          title: Row(
            children: [
              const Icon(Icons.call_split_rounded, color: AppColors.green),
              const SizedBox(width: 12),
              Expanded(child: Text('Dividir: ${product.name}', style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold))),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Si defines componentes, el plato se imprimirá por partes en cada cocina.',
                  style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 12),
                ),
                if (product.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, size: 14, color: textColor.withOpacity(0.5)),
                        const SizedBox(width: 8),
                        Expanded(child: Text('REF: ${product.description}', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 11, fontStyle: FontStyle.italic))),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (tempComponents.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('No hay divisiones definidas.', style: TextStyle(color: textColor.withOpacity(0.3), fontStyle: FontStyle.italic)),
                    ),
                  ),
                ...tempComponents.asMap().entries.map((entry) {
                  int idx = entry.key;
                  var comp = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(child: Text(comp['name'] ?? '', style: TextStyle(color: textColor, fontWeight: FontWeight.w600))),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: comp['station'] == '1' ? AppColors.red.withOpacity(0.1) : AppColors.green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('C${comp['station']}', style: TextStyle(color: comp['station'] == '1' ? AppColors.red : AppColors.green, fontWeight: FontWeight.bold, fontSize: 10)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red, size: 20),
                          onPressed: () => setModalState(() => tempComponents.removeAt(idx)),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                const Divider(),
                const SizedBox(height: 12),
                _buildAddComponentForm(isDark, textColor, (name, station) {
                  setModalState(() {
                    tempComponents.add({'name': name, 'station': station});
                  });
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('CANCELAR', style: TextStyle(color: textColor.withOpacity(0.5))),
            ),
            ElevatedButton(
              onPressed: () {
                _updateProductStation(product, product.station, tempComponents);
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.green),
              child: const Text('GUARDAR CAMBIOS'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddComponentForm(bool isDark, Color textColor, Function(String, String) onAdd) {
    final nameCtrl = TextEditingController();
    String station = '1';

    return StatefulBuilder(
      builder: (context, setFormState) => Row(
        children: [
          Expanded(
            child: TextField(
              controller: nameCtrl,
              style: TextStyle(color: textColor, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Nombre (ej: Papas)',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          DropdownButton<String>(
            value: station,
            dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            items: const [
              DropdownMenuItem(value: '1', child: Text('C1', style: TextStyle(fontSize: 12))),
              DropdownMenuItem(value: '2', child: Text('C2', style: TextStyle(fontSize: 12))),
            ],
            onChanged: (v) => setFormState(() => station = v!),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.green),
            onPressed: () {
              if (nameCtrl.text.isNotEmpty) {
                onAdd(nameCtrl.text, station);
                nameCtrl.clear();
              }
            },
          ),
        ],
      ),
    );
  }
}
