import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kimsa/providers/product_provider.dart';
import 'package:kimsa/providers/category_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/data/models/product_model.dart';
import 'package:kimsa/data/models/category_model.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/core/utils/image_utils.dart';

class MenuView extends StatefulWidget {
  final bool isMobile;
  const MenuView({super.key, required this.isMobile});

  @override
  State<MenuView> createState() => _MenuViewState();
}

class _MenuViewState extends State<MenuView> {
  String _searchQuery = '';
  String _selectedCategoryFilter = 'TODAS';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final Color cardBackground = isDark ? const Color(0xFF1A1A1A) : Colors.white;
    final Color borderColor = isDark ? Colors.white10 : Colors.black12;
    final Color textColor = isDark ? Colors.white : AppColors.headerDark;
    
    final categoryProvider = context.watch<CategoryProvider>();
    final provider = context.watch<ProductProvider>();
    List<ProductModel> products = provider.products;

    if (_selectedCategoryFilter != 'TODAS') {
      products = products.where((p) => p.categoryId == _selectedCategoryFilter).toList();
    }

    if (_searchQuery.isNotEmpty) {
      products = products.where((p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }

    return Container(
      margin: EdgeInsets.all(widget.isMobile ? 12 : 24),
      decoration: BoxDecoration(
        color: cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Toolbar
          Padding(
            padding: EdgeInsets.all(widget.isMobile ? 16 : 32),
            child: widget.isMobile 
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Catálogo', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor)),
                        _buildAddButton(true),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildSearchBar(isDark, categoryProvider, textColor),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Catálogo de Productos', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor)),
                          Text('Gestiona el inventario', style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.5))),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                    Expanded(
                      flex: 4,
                      child: _buildSearchBar(isDark, categoryProvider, textColor),
                    ),
                    const SizedBox(width: 32),
                    _buildAddButton(false),
                  ],
                ),
          ),

          Divider(height: 1, color: borderColor),

          // Header (Only Desktop)
          if (!widget.isMobile)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02),
              child: Row(
                children: [
                  _headerLabel('CATEGORÍA', 3, textColor),
                  _headerLabel('PRODUCTO', 4, textColor),
                  _headerLabel('PRECIO', 2, textColor),
                  _headerLabel('ESTADO', 2, textColor),
                  const SizedBox(width: 100),
                ],
              ),
            ),

          if (!widget.isMobile) Divider(height: 1, color: borderColor),

          // List content
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.green))
                : products.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        padding: EdgeInsets.all(widget.isMobile ? 12 : 24),
                        physics: const BouncingScrollPhysics(),
                        itemCount: products.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final product = products[index];
                          return _buildProductRow(product, widget.isMobile, isDark, textColor, borderColor, cardBackground);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _headerLabel(String label, int flex, Color textColor) => Expanded(
    flex: flex,
    child: Text(label, style: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1.5))
  );

  Widget _buildAddButton(bool isMobile) => ElevatedButton.icon(
    onPressed: () => _showProductDialog(null),
    icon: const Icon(Icons.add_rounded, size: 18),
    label: Text(isMobile ? 'Nuevo' : 'Nuevo Producto'),
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.green,
      foregroundColor: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 24, vertical: 18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 0,
      shadowColor: AppColors.green.withOpacity(0.4),
    ),
  );

  Widget _buildEmptyState() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.inventory_2_outlined, size: 64, color: AppColors.grey.withOpacity(0.3)),
        const SizedBox(height: 24),
        Text(_searchQuery.isNotEmpty ? 'No se encontraron resultados' : 'El inventario está vacío',
            style: const TextStyle(color: AppColors.grey, fontSize: 16, fontWeight: FontWeight.w600)),
      ],
    ),
  );

  Widget _buildSearchBar(bool isDark, CategoryProvider catProv, Color textColor) {
    return Row(
      children: [
        // Category Selector stylized as a chip
        Flexible(
          flex: widget.isMobile ? 2 : 1,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                value: _selectedCategoryFilter,
                icon: Icon(Icons.filter_list_rounded, color: textColor.withOpacity(0.5), size: 18),
                dropdownColor: isDark ? const Color(0xFF1A1A1A) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 0.5),
                items: [
                  const DropdownMenuItem(value: 'TODAS', child: Text('TODAS')),
                  ...catProv.categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name.toUpperCase()))),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedCategoryFilter = val);
                },
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Modern Search Bar
        Expanded(
          flex: widget.isMobile ? 3 : 2,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'Buscar...',
                hintStyle: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.w500),
                prefixIcon: Icon(Icons.search_rounded, color: textColor.withOpacity(0.3), size: 18),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductRow(ProductModel product, bool isMobile, bool isDark, Color textColor, Color borderColor, Color cardColor) {
    if (isMobile) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.02),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor.withOpacity(0.5)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _buildProductImage(product, 56),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: TextStyle(fontWeight: FontWeight.w800, color: textColor, fontSize: 15)),
                      const SizedBox(height: 4),
                      Text(
                        product.variations.isNotEmpty
                            ? 'Desde S/ ${product.variations.map((v) => (v["price"] as num).toDouble()).reduce((a, b) => a < b ? a : b).toStringAsFixed(2)}'
                            : 'S/ ${product.price.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.green, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                _buildRowAction(Icons.edit_outlined, AppColors.grey, () => _showProductDialog(product)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildCategoryChip(product, isDark, textColor),
                _buildStatusIndicator(product, isDark),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.01),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Expanded(flex: 3, child: _buildCategoryChip(product, isDark, textColor)),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                _buildProductImage(product, 44),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(product.name, style: TextStyle(fontWeight: FontWeight.w700, color: textColor, fontSize: 14, letterSpacing: -0.3), overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              product.variations.isNotEmpty
                  ? 'S/ ${product.variations.map((v) => (v["price"] as num).toDouble()).reduce((a, b) => a < b ? a : b).toStringAsFixed(2)}'
                  : 'S/ ${product.price.toStringAsFixed(2)}',
              style: TextStyle(fontWeight: FontWeight.w800, color: textColor, fontSize: 14),
            ),
          ),
          Expanded(flex: 2, child: _buildStatusIndicator(product, isDark)),
          SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildRowAction(Icons.edit_outlined, AppColors.grey, () => _showProductDialog(product)),
                const SizedBox(width: 8),
                _buildRowAction(Icons.delete_outline_rounded, AppColors.red, () => _confirmDelete(product)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductImage(ProductModel product, double size) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      color: Colors.black.withOpacity(0.05),
      borderRadius: BorderRadius.circular(12),
      image: product.imageUrl.isNotEmpty
          ? DecorationImage(
              image: CachedNetworkImageProvider(ImageUtils.getOptimizedUrl(product.imageUrl, width: 200)),
              fit: BoxFit.cover)
          : null,
    ),
    child: product.imageUrl.isEmpty ? Icon(Icons.restaurant_rounded, color: AppColors.grey.withOpacity(0.5), size: size * 0.4) : null,
  );

  Widget _buildCategoryChip(ProductModel product, bool isDark, Color textColor) => Consumer<CategoryProvider>(
    builder: (context, catProv, _) {
      final cat = catProv.categories.firstWhere((c) => c.id == product.categoryId, 
        orElse: () => CategoryModel(id: '', name: 'NINGUNA', iconName: ''));
      return UnconstrainedBox(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(cat.name.toUpperCase(), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 9, color: textColor.withOpacity(0.6), letterSpacing: 0.5)),
        ),
      );
    }
  );

  Widget _buildStatusIndicator(ProductModel product, bool isDark) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: product.isAvailable ? AppColors.green : AppColors.red)),
      const SizedBox(width: 8),
      Text(product.isAvailable ? 'INSTOCK' : 'AGOTADO', 
        style: TextStyle(color: product.isAvailable ? AppColors.green : AppColors.red, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1)),
    ],
  );

  Widget _buildRowAction(IconData icon, Color color, VoidCallback onTap) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    ),
  );

  void _showProductDialog(ProductModel? product) {
    final bool isMobile = MediaQuery.of(context).size.width < 1100;
    final isEditing = product != null;
    final nameCtrl = TextEditingController(text: isEditing ? product.name : '');
    final descCtrl =
        TextEditingController(text: isEditing ? product.description : '');
    final priceCtrl =
        TextEditingController(text: isEditing ? product.price.toString() : '');
    String selectedCategoryId = isEditing ? product.categoryId : '';
    final imgCtrl =
        TextEditingController(text: isEditing ? product.imageUrl : '');
    final sortOrderCtrl = 
        TextEditingController(text: isEditing ? product.sortOrder.toString() : '0');
    bool isAvailable = isEditing ? product.isAvailable : true;
    bool isLoading = false;
    List<Map<String, dynamic>> variations =
        isEditing ? List<Map<String, dynamic>>.from(product.variations) : [];
    List<Map<String, dynamic>> localComponents = 
        isEditing ? List<Map<String, dynamic>>.from(product.components) : [];
    String selectedStation = isEditing ? product.station : '0';

    Uint8List? selectedImageBytes;
    String? selectedImageName;

    final picker = ImagePicker();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
        final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        String? errorMessage;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: bgColor,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(
                      isEditing
                          ? Icons.edit_rounded
                          : Icons.add_circle_outline_rounded,
                      color: textColor),
                  const SizedBox(width: 8),
                  Text(isEditing ? 'Editar Producto' : 'Nuevo Producto',
                      style: TextStyle(fontWeight: FontWeight.w800, color: textColor)),
                ],
              ),
              content: SizedBox(
                width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                            labelText: 'Nombre del Producto',
                            labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                            border: const OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: descCtrl,
                        minLines: 2,
                        maxLines: 4,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                            labelText: 'Descripción (Ingredientes, detalles)',
                            labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                            border: const OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: sortOrderCtrl,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                            labelText: 'Orden de aparición (Ej: 1, 2, 3...)',
                            labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                            border: const OutlineInputBorder(),
                            helperText: 'Deja 0 para el orden por defecto',
                            helperStyle: TextStyle(color: textColor.withOpacity(0.5))),
                      ),
                      const SizedBox(height: 16),
                      Consumer<CategoryProvider>(
                          builder: (context, catProv, _) {
                        final cats = catProv.categories;
                        // Si está vacío y hay categorías, auto-seleccionar la primera
                        if (selectedCategoryId.isEmpty && cats.isNotEmpty) {
                          selectedCategoryId = cats.first.id;
                        }
                        return DropdownButtonFormField<String>(
                          value: cats.any((c) => c.id == selectedCategoryId)
                              ? selectedCategoryId
                              : null,
                          dropdownColor: bgColor,
                          decoration: InputDecoration(
                              labelText: 'Categoría',
                              labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                              border: const OutlineInputBorder()),
                          items: cats
                              .map((c) => DropdownMenuItem(
                                  value: c.id, child: Text(c.name, style: TextStyle(color: textColor))))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() {
                                selectedCategoryId = val;
                              });
                            }
                          },
                          hint: Text('Seleccionar...', style: TextStyle(color: textColor.withOpacity(0.5))),
                        );
                      }),
                      const SizedBox(height: 16),
                      if (variations.isEmpty)
                        TextField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style: TextStyle(color: textColor),
                          decoration: InputDecoration(
                              labelText: 'Precio (S/)',
                              labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                              border: const OutlineInputBorder(),
                              prefixText: 'S/ '),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: AppColors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8)),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: AppColors.green, size: 20),
                              SizedBox(width: 8),
                              Expanded(
                                  child: Text(
                                      'El precio base se calculará automáticamente desde la variante más económica.',
                                      style: TextStyle(
                                          color: AppColors.green,
                                          fontSize: 13))),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                      // Image Picker Section
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: imgCtrl,
                              readOnly: true,
                              style: TextStyle(color: textColor),
                              decoration: InputDecoration(
                                  labelText: 'Imagen (Local o URL)',
                                  labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                                  border: const OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.image_outlined, color: textColor)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () async {
                              final pickedFile = await picker.pickImage(
                                  source: ImageSource.gallery);
                              if (pickedFile != null) {
                                final bytes = await pickedFile.readAsBytes();
                                setDialogState(() {
                                  selectedImageBytes = bytes;
                                  selectedImageName = pickedFile.name;
                                  imgCtrl.text =
                                      'Archivo: ${pickedFile.name}';
                                });
                              }
                            },
                            style: ElevatedButton.styleFrom(
                                backgroundColor: isDark ? Colors.black45 : AppColors.background,
                                foregroundColor: isDark ? Colors.white : AppColors.headerDark,
                                side: BorderSide(
                                    color: isDark ? Colors.white24 : AppColors.lightGrey),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 20),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8))),
                            child: const Icon(Icons.attach_file_rounded),
                          ),
                        ],
                      ),
                      if (selectedImageBytes != null ||
                          (isEditing && product.imageUrl.isNotEmpty))
                        Container(
                          margin: const EdgeInsets.only(top: 16),
                          height: 120,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.lightGrey.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(8),
                            image: selectedImageBytes != null
                                ? DecorationImage(
                                    image: MemoryImage(selectedImageBytes!),
                                    fit: BoxFit.cover)
                                  : (product!.imageUrl.isNotEmpty
                                      ? DecorationImage(
                                          image: CachedNetworkImageProvider(
                                            ImageUtils.getOptimizedUrl(product.imageUrl, width: 400)
                                          ),
                                          fit: BoxFit.cover)
                                      : null),
                          ),
                        ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        title: Text('¿Disponible para la venta?',
                            style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
                        activeColor: AppColors.green,
                        value: isAvailable,
                        onChanged: (val) =>
                            setDialogState(() => isAvailable = val),
                        contentPadding: EdgeInsets.zero,
                      ),
                       const SizedBox(height: 16),
                      Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Estación de Impresión Principal',
                              style: TextStyle(fontWeight: FontWeight.w600, color: textColor))),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: selectedStation,
                        dropdownColor: bgColor,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.print_rounded, color: textColor.withOpacity(0.5)),
                          border: const OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: '1', child: Text('Cocina 1')),
                          DropdownMenuItem(value: '2', child: Text('Cocina 2')),
                        ],
                        onChanged: (v) => setDialogState(() => selectedStation = v ?? '1'),
                      ),
                      const SizedBox(height: 24),
                      Align(
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              Text('Distribución de Componentes',
                                  style: TextStyle(fontWeight: FontWeight.w700, color: textColor)),
                              const SizedBox(width: 8),
                              Icon(Icons.call_split_rounded, size: 16, color: AppColors.green.withOpacity(0.5)),
                            ],
                          )),
                      const SizedBox(height: 4),
                      Text('Usa esto para mandar partes del plato a otra cocina (ej: Papas a C2).',
                          style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 11)),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                            border: Border.all(color: isDark ? Colors.white24 : AppColors.lightGrey),
                            borderRadius: BorderRadius.circular(8),
                            color: isDark ? Colors.white.withOpacity(0.01) : Colors.black.withOpacity(0.01)),
                        child: Column(
                          children: [
                            ...localComponents.map((c) {
                              return ListTile(
                                dense: true,
                                leading: Icon(Icons.subdirectory_arrow_right_rounded, size: 16, color: AppColors.green),
                                title: Text(c['name'] ?? '', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
                                subtitle: Text('Hacia: Cocina ${c['station'] ?? '1'}', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 10)),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppColors.red, size: 16),
                                  onPressed: () {
                                    setDialogState(() {
                                      localComponents.remove(c);
                                    });
                                  },
                                ),
                              );
                            }).toList(),
                            TextButton.icon(
                              onPressed: () {
                                _showComponentSplitDialog(context, (name, station) {
                                  setDialogState(() {
                                    localComponents.add({'name': name, 'station': station});
                                  });
                                });
                              },
                              icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                              label: const Text('Dividir Ticket (Ruta)', style: TextStyle(fontSize: 12)),
                            )
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Variantes (Tamaños o Tipos)',
                              style: TextStyle(fontWeight: FontWeight.w600, color: textColor))),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                            border: Border.all(color: isDark ? Colors.white24 : AppColors.lightGrey),
                            borderRadius: BorderRadius.circular(8)),
                        child: Column(
                          children: [
                            ...variations.asMap().entries.map((entry) {
                              final index = entry.key;
                              final variation = entry.value;
                              return ListTile(
                                dense: true,
                                title: Text(variation['name'] ?? '', style: TextStyle(color: textColor)),
                                subtitle: Text(
                                    'S/ ${(variation["price"] as num).toDouble().toStringAsFixed(2)}', style: TextStyle(color: textColor.withOpacity(0.7))),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: AppColors.red, size: 18),
                                  onPressed: () => setDialogState(
                                      () => variations.removeAt(index)),
                                ),
                              );
                            }),
                            TextButton.icon(
                              onPressed: () {
                                _showVariationDialog(context, (name, price) {
                                  setDialogState(() {
                                    variations
                                        .add({'name': name, 'price': price});
                                  });
                                });
                              },
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Añadir Variante'),
                            )
                          ],
                        ),
                      ),
                      if (errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(
                            errorMessage!,
                            style: const TextStyle(
                                color: AppColors.red,
                                fontSize: 13,
                                fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                if (!isLoading)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar',
                        style: TextStyle(color: AppColors.grey)),
                  ),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          final price = variations.isNotEmpty
                              ? (variations
                                  .map((v) => (v['price'] as num).toDouble())
                                  .reduce((a, b) => a < b ? a : b))
                              : (double.tryParse(priceCtrl.text) ?? 0);
                          if (nameCtrl.text.isEmpty ||
                              selectedCategoryId.isEmpty ||
                              (variations.isEmpty && price <= 0)) {
                            setDialogState(() {
                              errorMessage = 'Por favor, completa todos los campos correctamente.';
                            });
                            return;
                          }

                          setDialogState(() {
                            isLoading = true;
                            errorMessage = null;
                          });

                          final provider = context.read<ProductProvider>();
                          String finalImageUrl =
                              isEditing ? product.imageUrl : '';

                          try {
                            if (selectedImageBytes != null &&
                                selectedImageName != null) {
                              final uniqueName =
                                  '${DateTime.now().millisecondsSinceEpoch}_$selectedImageName';
                              finalImageUrl = await provider.uploadImage(
                                  selectedImageBytes!, uniqueName);
                            }

                            final newProduct = ProductModel(
                              id: isEditing ? product.id : '',
                              name: nameCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              categoryId: selectedCategoryId,
                              price: price,
                              variations: variations,
                              imageUrl: finalImageUrl,
                              isAvailable: isAvailable,
                              sortOrder: int.tryParse(sortOrderCtrl.text) ?? 0,
                              station: selectedStation,
                              components: localComponents,
                            );

                            if (isEditing) {
                              await provider.updateProduct(newProduct);
                            } else {
                              await provider.addProduct(newProduct);
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                          } catch (e) {
                            if (ctx.mounted) {
                              setDialogState(() {
                                errorMessage = 'Error: $e';
                                isLoading = false;
                              });
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: Colors.white),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text(isEditing ? 'Guardar Cambios' : 'Crear Producto'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showComponentSplitDialog(BuildContext context, Function(String, String) onAdd) {
    final nameCtrl = TextEditingController();
    String station = '1';

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          title: const Text('Dividir Ticket (Ruta)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nombre de la parte (ej: Papas)'),
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: station,
                dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                decoration: const InputDecoration(labelText: 'Estación de Destino'),
                items: const [
                  DropdownMenuItem(value: '1', child: Text('Cocina 1')),
                  DropdownMenuItem(value: '2', child: Text('Cocina 2')),
                ],
                onChanged: (v) => station = v ?? '1',
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.isNotEmpty) {
                  onAdd(nameCtrl.text.trim(), station);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Añadir'),
            ),
          ],
        );
      },
    );
  }

  void _confirmDelete(ProductModel product) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          title: const Text('Eliminar Producto',
              style: TextStyle(
                  color: AppColors.red, fontWeight: FontWeight.bold)),
          content: Text(
              '¿Estás seguro que deseas eliminar "${product.name}"? Esta acción no se puede deshacer.',
              style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar',
                    style: TextStyle(color: AppColors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.red,
                  foregroundColor: Colors.white),
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await context
                      .read<ProductProvider>()
                      .deleteProduct(product.id);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Producto eliminado'),
                            backgroundColor: AppColors.green));
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Error: $e'),
                        backgroundColor: AppColors.red));
                  }
                }
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      });
  }

  void _showVariationDialog(
      BuildContext context, Function(String, double) onAdd) {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final bool isMobile = MediaQuery.of(context).size.width < 1100;

    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
        final textColor = isDark ? Colors.white : Colors.black87;
        
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          title: Text('Añadir Variante', style: TextStyle(color: textColor)),
          content: SizedBox(
            width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameCtrl,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                        labelText: 'Nombre (ej. Familiar)',
                        labelStyle: TextStyle(color: textColor.withOpacity(0.7)))),
                const SizedBox(height: 16),
                TextField(
                    controller: priceCtrl,
                    style: TextStyle(color: textColor),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        InputDecoration(
                          labelText: 'Precio (S/)',
                          labelStyle: TextStyle(color: textColor.withOpacity(0.7))
                        )),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                final price = double.tryParse(priceCtrl.text) ?? 0;
                if (nameCtrl.text.isNotEmpty && price > 0) {
                  onAdd(nameCtrl.text.trim(), price);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Añadir'),
            ),
          ],
        );
      });
  }
}
