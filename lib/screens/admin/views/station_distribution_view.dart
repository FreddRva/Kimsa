import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kimsa/providers/product_provider.dart';
import 'package:kimsa/providers/category_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/data/models/product_model.dart';
import 'package:kimsa/data/models/category_model.dart';
import 'package:kimsa/core/app_colors.dart';

class StationDistributionView extends StatefulWidget {
  final bool isMobile;
  const StationDistributionView({super.key, required this.isMobile});

  @override
  State<StationDistributionView> createState() => _StationDistributionViewState();
}

class _StationDistributionViewState extends State<StationDistributionView> {
  bool _isSaving = false;
  Map<String, String> _tempStations = {};
  Map<String, List<Map<String, dynamic>>> _tempComponents = {};
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCurrentData();
    });
  }

  void _loadCurrentData() {
    final products = context.read<ProductProvider>().products;
    for (var p in products) {
      _tempStations[p.id] = p.station;
      _tempComponents[p.id] = List<Map<String, dynamic>>.from(p.components);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;

    final categoryProvider = context.watch<CategoryProvider>();
    final productProvider = context.watch<ProductProvider>();

    return Container(
      margin: EdgeInsets.all(widget.isMobile ? 12 : 32),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 30,
            offset: const Offset(0, 15),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(32),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Distribución de Estaciones',
                              style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: textColor,
                                  letterSpacing: -0.5)),
                          Text('Gestiona las rutas de impresión de tus productos masivamente.',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: textColor.withOpacity(0.5),
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    if (_hasChanges)
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveAllChanges,
                        icon: _isSaving 
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.save_rounded, size: 18),
                        label: Text(_isSaving ? 'Guardando...' : 'Guardar Rutas'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                  ],
                ),
              ),

              Divider(height: 1, color: borderColor),

              // Desktop Header Labels
              if (!widget.isMobile)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02),
                  child: Row(
                    children: [
                      _headerLabel('PRODUCTO', 5, textColor),
                      _headerLabel('RUTA ACTUAL', 4, textColor),
                      _headerLabel('ESTADO', 2, textColor),
                    ],
                  ),
                ),

              if (!widget.isMobile) Divider(height: 1, color: borderColor),

              // List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(24),
                  physics: const BouncingScrollPhysics(),
                  itemCount: categoryProvider.categories.length,
                  itemBuilder: (context, catIndex) {
                    final cat = categoryProvider.categories[catIndex];
                    final catProducts = productProvider.products.where((p) => p.categoryId == cat.id).toList();
                    if (catProducts.isEmpty) return const SizedBox.shrink();

                    return _buildCategoryGroup(cat, catProducts, isDark, textColor, borderColor);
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

  Widget _buildCategoryGroup(CategoryModel cat, List<ProductModel> products, bool isDark, Color textColor, Color borderColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 24, 8, 12),
          child: Row(
            children: [
              Icon(Icons.folder_open_rounded, size: 16, color: AppColors.green.withOpacity(0.5)),
              const SizedBox(width: 12),
              Text(cat.name.toUpperCase(), 
                style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
            ],
          ),
        ),
        ...products.map((p) => _buildProductRow(p, isDark, textColor, borderColor)).toList(),
      ],
    );
  }

  Widget _buildProductRow(ProductModel p, bool isDark, Color textColor, Color borderColor) {
    final currentStation = _tempStations[p.id] ?? p.station;
    final components = _tempComponents[p.id] ?? [];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.01) : Colors.black.withOpacity(0.01),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor.withOpacity(0.3)),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        iconColor: AppColors.green,
        collapsedIconColor: textColor.withOpacity(0.3),
        title: Row(
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: TextStyle(color: textColor, fontWeight: FontWeight.w700, fontSize: 14)),
                  if (components.isNotEmpty)
                    Text('${components.length} componentes divididos', 
                      style: TextStyle(color: AppColors.green, fontWeight: FontWeight.bold, fontSize: 10)),
                ],
              ),
            ),
            if (!widget.isMobile)
              Expanded(
                flex: 4,
                child: _buildStationSelector(p.id, currentStation, isDark, textColor),
              ),
            if (!widget.isMobile)
              Expanded(
                flex: 2,
                child: _buildStatusChip(p.isAvailable),
              ),
          ],
        ),
        children: [
          if (widget.isMobile)
            Padding(
              padding: const EdgeInsets.all(24),
              child: _buildStationSelector(p.id, currentStation, isDark, textColor),
            ),
          
          Divider(height: 1, color: borderColor.withOpacity(0.2)),
          
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('COMPONENTES PERSONALIZADOS', 
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: textColor.withOpacity(0.4), letterSpacing: 1)),
                    TextButton.icon(
                      onPressed: () => _addComponent(p.id),
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 14),
                      label: const Text('AÑADIR RUTA', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (components.isEmpty)
                  Center(child: Text('Sin divisiones de ticket', style: TextStyle(color: textColor.withOpacity(0.2), fontSize: 12)))
                else
                  ...components.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final comp = entry.value;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.black26 : Colors.white24,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.subdirectory_arrow_right_rounded, size: 14, color: AppColors.green),
                          const SizedBox(width: 12),
                          Expanded(child: Text(comp['name'], style: TextStyle(color: textColor, fontWeight: FontWeight.w600, fontSize: 13))),
                          _buildMiniStationSelector(p.id, idx, comp['station'], isDark, textColor),
                          IconButton(
                            onPressed: () => _removeComponent(p.id, idx),
                            icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.red),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStationSelector(String productId, String current, bool isDark, Color textColor) {
    return Row(
      children: [
        _stationOption(productId, '1', 'Cocina 1', current == '1', isDark, textColor),
        const SizedBox(width: 12),
        _stationOption(productId, '2', 'Cocina 2', current == '2', isDark, textColor),
      ],
    );
  }

  Widget _stationOption(String productId, String value, String label, bool isSelected, bool isDark, Color textColor) {
    final activeColor = value == '0' ? AppColors.grey : AppColors.green;
    return InkWell(
      onTap: () {
        setState(() {
          _tempStations[productId] = value;
          _hasChanges = true;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? activeColor : textColor.withOpacity(0.1)),
        ),
        child: Text(label.toUpperCase(), 
          style: TextStyle(
            color: isSelected ? Colors.white : textColor.withOpacity(0.4), 
            fontWeight: FontWeight.w900, 
            fontSize: 9, 
            letterSpacing: 0.5)),
      ),
    );
  }

  Widget _buildMiniStationSelector(String productId, int compIdx, String current, bool isDark, Color textColor) {
    return Row(
      children: ['1', '2'].map((v) {
        final isSelected = current == v;
        return Padding(
          padding: const EdgeInsets.only(left: 8),
          child: InkWell(
            onTap: () {
              setState(() {
                _tempComponents[productId]![compIdx]['station'] = v;
                _hasChanges = true;
              });
            },
            child: Container(
              width: 36, height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.green : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? AppColors.green : textColor.withOpacity(0.1)),
              ),
              child: Text(v, style: TextStyle(color: isSelected ? Colors.white : textColor.withOpacity(0.4), fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStatusChip(bool isAvailable) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: (isAvailable ? AppColors.green : AppColors.red).withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(isAvailable ? 'STOCK' : 'AGOTADO', 
        style: TextStyle(color: isAvailable ? AppColors.green : AppColors.red, fontWeight: FontWeight.w900, fontSize: 8)),
    );
  }

  void _addComponent(String productId) {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dividir Ticket'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Nombre (ej: Papas)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isNotEmpty) {
                setState(() {
                  _tempComponents[productId]!.add({'name': nameCtrl.text.trim(), 'station': '1'});
                  _hasChanges = true;
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Añadir'),
          ),
        ],
      )
    );
  }

  void _removeComponent(String productId, int idx) {
    setState(() {
      _tempComponents[productId]!.removeAt(idx);
      _hasChanges = true;
    });
  }

  Future<void> _saveAllChanges() async {
    setState(() => _isSaving = true);
    try {
      final provider = context.read<ProductProvider>();
      for (var productId in _tempStations.keys) {
        final product = provider.products.firstWhere((p) => p.id == productId);
        final newStation = _tempStations[productId]!;
        final newComponents = _tempComponents[productId]!;
        
        if (product.station != newStation || product.components.length != newComponents.length) {
          final updated = ProductModel(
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
            components: newComponents,
          );
          await provider.updateProduct(updated);
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rutas de impresión actualizadas con éxito'), backgroundColor: AppColors.green));
        setState(() {
          _hasChanges = false;
          _isSaving = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.red));
        setState(() => _isSaving = false);
      }
    }
  }
}
