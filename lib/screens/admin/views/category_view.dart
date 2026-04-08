import 'dart:ui';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kimsa/providers/category_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/data/models/category_model.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/core/utils/image_utils.dart';

class CategoryView extends StatefulWidget {
  final bool isMobile;
  const CategoryView({super.key, required this.isMobile});

  @override
  State<CategoryView> createState() => _CategoryViewState();
}

class _CategoryViewState extends State<CategoryView> {
  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    final provider = context.watch<CategoryProvider>();
    final categories = provider.categories;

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
                          Text('Gestión de Categorías', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: textColor, letterSpacing: -0.5)),
                          Text('Organiza tu menú por secciones lógicas', style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.5), fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    _buildAddButton(widget.isMobile),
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
                      _headerLabel('ORDEN', 2, textColor),
                      _headerLabel('CATEGORÍA', 6, textColor),
                      _headerLabel('ESTADO', 2, textColor),
                      const SizedBox(width: 100),
                    ],
                  ),
                ),

              if (!widget.isMobile) Divider(height: 1, color: borderColor),

              // Main List
              Expanded(
                child: provider.isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.green))
                    : categories.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.all(24),
                            physics: const BouncingScrollPhysics(),
                            itemCount: categories.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              return _buildCategoryRow(categories[index], widget.isMobile, isDark, textColor, borderColor, cardColor);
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

  Widget _buildAddButton(bool isMobile) => ElevatedButton.icon(
    onPressed: () => _showCategoryDialog(null),
    icon: const Icon(Icons.add_rounded, size: 18),
    label: Text(isMobile ? 'Nuevo' : 'Nueva Categoría'),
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
        Icon(Icons.category_outlined, size: 64, color: AppColors.grey.withOpacity(0.3)),
        const SizedBox(height: 24),
        const Text('No hay categorías configuradas',
            style: TextStyle(color: AppColors.grey, fontSize: 16, fontWeight: FontWeight.w600)),
      ],
    ),
  );

  Widget _buildCategoryRow(CategoryModel category, bool isMobile, bool isDark, Color textColor, Color borderColor, Color cardColor) {
    if (isMobile) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.02),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor.withOpacity(0.5)),
        ),
        child: Row(
          children: [
            _buildCategoryImage(category, 48),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(category.name, style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 4),
                  _buildStatusIndicator(category, isDark),
                ],
              ),
            ),
            _buildRowAction(Icons.edit_outlined, AppColors.grey, () => _showCategoryDialog(category)),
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
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              alignment: Alignment.centerLeft,
              child: Text(category.sortOrder.toString().padLeft(2, '0'), 
                style: TextStyle(fontWeight: FontWeight.w900, color: textColor.withOpacity(0.4), fontSize: 12, letterSpacing: 1)),
            ),
          ),
          Expanded(
            flex: 6,
            child: Row(
              children: [
                _buildCategoryImage(category, 40),
                const SizedBox(width: 16),
                Text(category.name, style: TextStyle(color: textColor, fontWeight: FontWeight.w700, fontSize: 14)),
              ],
            ),
          ),
          Expanded(flex: 2, child: _buildStatusIndicator(category, isDark)),
          SizedBox(
            width: 100,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildRowAction(Icons.edit_outlined, AppColors.grey, () => _showCategoryDialog(category)),
                const SizedBox(width: 8),
                _buildRowAction(Icons.delete_outline_rounded, AppColors.red, () => _confirmDeleteCategory(category)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryImage(CategoryModel category, double size) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      color: Colors.black.withOpacity(0.05),
      borderRadius: BorderRadius.circular(12),
      image: category.imageUrl != null && category.imageUrl!.isNotEmpty
          ? DecorationImage(
              image: CachedNetworkImageProvider(ImageUtils.getOptimizedUrl(category.imageUrl!, width: 200)),
              fit: BoxFit.cover)
          : null,
    ),
    child: category.imageUrl == null || category.imageUrl!.isEmpty 
        ? Icon(Icons.category_rounded, color: AppColors.grey.withOpacity(0.5), size: size * 0.4) 
        : null,
  );

  Widget _buildStatusIndicator(CategoryModel category, bool isDark) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: category.isActive ? AppColors.green : AppColors.red)),
      const SizedBox(width: 8),
      Text(category.isActive ? 'ACTIVA' : 'INACTIVA', 
        style: TextStyle(color: category.isActive ? AppColors.green : AppColors.red, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1)),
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

  void _showCategoryDialog(CategoryModel? category) {
    final bool isMobile = MediaQuery.of(context).size.width < 1100;
    final isEditing = category != null;
    final nameCtrl = TextEditingController(text: isEditing ? category.name : '');
    final orderCtrl = TextEditingController(text: isEditing ? category.sortOrder.toString() : '0');
    String selectedStation = isEditing ? category.station : '1';
    bool isActive = isEditing ? category.isActive : true;
    bool isLoading = false;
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

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            backgroundColor: bgColor,
            title: Text(isEditing ? 'Editar Categoría' : 'Nueva Categoría', style: TextStyle(color: textColor)),
            content: SizedBox(
              width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 350,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                        controller: nameCtrl,
                        style: TextStyle(color: textColor),
                        decoration: InputDecoration(
                            labelText: 'Nombre',
                            labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                            border: const OutlineInputBorder())),
                    const SizedBox(height: 16),
                    TextField(
                        controller: orderCtrl,
                        style: TextStyle(color: textColor),
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: 'Orden de aparición',
                            labelStyle: TextStyle(color: textColor.withOpacity(0.7)),
                            border: const OutlineInputBorder())),
                    const SizedBox(height: 16),
                    // Image Picker
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedImageName ?? (isEditing && (category.imageUrl?.isNotEmpty ?? false) ? 'Imagen actual cargada' : 'Sin imagen seleccionada'),
                            style: const TextStyle(fontSize: 12, color: AppColors.grey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            final pickedFile = await picker.pickImage(source: ImageSource.gallery);
                            if (pickedFile != null) {
                              final bytes = await pickedFile.readAsBytes();
                              setDialogState(() {
                                selectedImageBytes = bytes;
                                selectedImageName = pickedFile.name;
                              });
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark ? Colors.black45 : Colors.grey[200]
                          ),
                          child: Icon(Icons.image_search_rounded, size: 18, color: textColor),
                        ),
                      ],
                    ),
                    if (selectedImageBytes != null || (isEditing && (category.imageUrl?.isNotEmpty ?? false)))
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        height: 80,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: selectedImageBytes != null
                            ? DecorationImage(image: MemoryImage(selectedImageBytes!), fit: BoxFit.cover)
                            : DecorationImage(
                                image: CachedNetworkImageProvider(
                                  ImageUtils.getOptimizedUrl(category!.imageUrl!, width: 200)
                                ), 
                                fit: BoxFit.cover
                              ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Estación de Impresión', 
                        style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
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
                    const SizedBox(height: 16),
                    SwitchListTile(
                         title: Text('¿Categoría Activa?', style: TextStyle(color: textColor)),
                        activeColor: AppColors.green,
                        value: isActive,
                        onChanged: (v) => setDialogState(() => isActive = v)),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            actions: [
              if (!isLoading)
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar',
                        style: TextStyle(color: AppColors.grey))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white),
                onPressed: isLoading
                    ? null
                    : () async {
                        if (nameCtrl.text.isEmpty) return;
                        setDialogState(() => isLoading = true);
                        final prov = context.read<CategoryProvider>();

                        String? finalImageUrl = isEditing ? category.imageUrl : null;
                        try {
                          if (selectedImageBytes != null && selectedImageName != null) {
                            finalImageUrl = await prov.uploadImage(selectedImageBytes!, selectedImageName!);
                          }

                          final newCat = CategoryModel(
                              id: isEditing ? category.id : '',
                              name: nameCtrl.text.trim(),
                              iconName: isEditing
                                  ? category.iconName
                                  : 'local_pizza',
                              imageUrl: finalImageUrl,
                              sortOrder: int.tryParse(orderCtrl.text) ?? 0,
                              station: selectedStation,
                              isActive: isActive);

                          if (isEditing) {
                            await prov.updateCategory(newCat);
                          } else {
                            await prov.addCategory(newCat);
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          setDialogState(() => isLoading = false);
                        }
                      },
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(isEditing ? 'Guardar Cambios' : 'Crear'),
              )
            ],
          ),
        );
      }
    );
  }

  void _confirmDeleteCategory(CategoryModel category) {
    showDialog(
      context: context,
      builder: (ctx) {
        final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
        final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        return AlertDialog(
          backgroundColor: bgColor,
          title: const Text('Eliminar Categoría', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.bold)),
          content: Text(
              '¿Seguro que deseas eliminar la categoría "${category.name}"? Los productos vinculados se verán afectados.',
              style: TextStyle(color: textColor)),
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
                  await context
                      .read<CategoryProvider>()
                      .deleteCategory(category.id);
                },
                child: const Text('Eliminar Acceso'))
          ],
        );
      });
  }
}
