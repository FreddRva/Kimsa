import 'package:flutter/material.dart';
import '../core/app_colors.dart';

class ConfigScreen extends StatefulWidget {
  const ConfigScreen({super.key});

  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  int _selectedIndex = 0;

  final List<String> _menus = ['Productos', 'Categorías', 'Mesas'];
  final List<IconData> _menuIcons = [
    Icons.inventory_2_rounded,
    Icons.category_rounded,
    Icons.table_restaurant_rounded
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: Row(
        children: [
          // Sidebar
          Container(
            width: 280,
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.headerDark,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.settings_suggest_rounded, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Text(
                          'Catálogo y Configuración',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.headerDark, height: 1.2),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: _menus.length,
                    itemBuilder: (context, index) {
                      final isSelected = _selectedIndex == index;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                        child: InkWell(
                          onTap: () => setState(() => _selectedIndex = index),
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.green.withOpacity(0.1) : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _menuIcons[index],
                                  color: isSelected ? AppColors.green : AppColors.grey,
                                  size: 22,
                                ),
                                const SizedBox(width: 16),
                                Text(
                                  _menus[index],
                                  style: TextStyle(
                                    color: isSelected ? AppColors.greenDark : AppColors.darkGrey,
                                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(height: 1, color: AppColors.lightGrey),
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    label: const Text('Volver al Administrador', style: TextStyle(fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.darkGrey,
                      side: const BorderSide(color: AppColors.lightGrey),
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Main Panel
          Expanded(
            child: Column(
              children: [
                _buildTopHeader(),
                Expanded(
                  child: _buildCurrentView(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHeader() {
    final String currentMenu = _menus[_selectedIndex];
    // Remove plural for the 'Nuevo' button (naive implementation for these 3 terms)
    final String singular = currentMenu == 'Categorías' ? 'Categoría' : currentMenu.substring(0, currentMenu.length - 1);

    return Container(
      height: 88,
      padding: const EdgeInsets.symmetric(horizontal: 48),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.lightGrey, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gestión de $currentMenu',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.headerDark,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Administra tu catálogo de forma centralizada',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.grey,
                ),
              ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: () {
              // TODO: Abrir right drawer para crear nuevo item
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              elevation: 4,
              shadowColor: AppColors.green.withOpacity(0.4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(
              'Nuevo $singular',
              style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentView() {
    switch (_selectedIndex) {
      case 0:
        return _buildProductsTable();
      case 1:
        return _buildCategoriesTable();
      case 2:
        return _buildTablesConfigTable();
      default:
        return const SizedBox.shrink();
    }
  }

  // --- TABLAS DE DATOS SIMULADAS --- //

  Widget _buildProductsTable() {
    return Container(
      margin: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTableHeader(['FOTO', 'NOMBRE', 'CATEGORÍA', 'PRECIO', 'ESTADO', 'ACCIONES']),
          Expanded(
            child: ListView(
              children: [
                _buildProductRow('Pizza Española', 'Pizzas', 19.00, true),
                _buildProductRow('Hamburguesa Clásica', 'Hamburguesas', 14.50, true),
                _buildProductRow('Gaseosa 1.5L', 'Bebidas', 12.00, false),
                _buildProductRow('Pizza Hawaiana II', 'Pizzas', 19.00, true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductRow(String name, String cat, double price, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.lightGrey)),
      ),
      child: Row(
        children: [
          Expanded(child: Container(width: 40, height: 40, decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(8)), child: Icon(Icons.fastfood, color: AppColors.grey, size: 20))),
          Expanded(flex: 2, child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.headerDark))),
          Expanded(flex: 2, child: Text(cat, style: const TextStyle(color: AppColors.darkGrey))),
          Expanded(flex: 2, child: Text('S/ ${price.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.darkGrey))),
          Expanded(flex: 2, child: _buildStatusSwitch(active)),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.darkGrey, size: 20), onPressed: () {}),
                IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.red, size: 20), onPressed: () {}),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesTable() {
    return Container(
      margin: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTableHeader(['ÍCONO', 'NOMBRE', 'CANTIDAD PRODUCTOS', 'ESTADO', 'ACCIONES']),
          Expanded(
            child: ListView(
              children: [
                _buildCategoryRow('Pizzas', Icons.local_pizza, 12, true),
                _buildCategoryRow('Hamburguesas', Icons.lunch_dining, 5, true),
                _buildCategoryRow('Bebidas', Icons.local_drink, 8, true),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildCategoryRow(String name, IconData icon, int count, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.lightGrey)),
      ),
      child: Row(
        children: [
          Expanded(child: Icon(icon, color: AppColors.red, size: 24)),
          Expanded(flex: 2, child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.headerDark))),
          Expanded(flex: 2, child: Text('$count productos', style: const TextStyle(color: AppColors.darkGrey))),
          Expanded(flex: 2, child: _buildStatusSwitch(active)),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.darkGrey, size: 20), onPressed: () {}),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTablesConfigTable() {
    return Container(
      margin: const EdgeInsets.all(48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightGrey),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTableHeader(['MESA', 'CAPACIDAD', 'ZONA', 'ESTADO', 'ACCIONES']),
          Expanded(
            child: ListView(
              children: [
                _buildTableConfigRow('Mesa 01', '4 personas', 'Principal', true),
                _buildTableConfigRow('Mesa 02', '2 personas', 'Principal', true),
                _buildTableConfigRow('Terraza 01', '6 personas', 'Terraza', false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableConfigRow(String name, String cap, String zone, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.lightGrey)),
      ),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.headerDark))),
          Expanded(flex: 2, child: Text(cap, style: const TextStyle(color: AppColors.darkGrey))),
          Expanded(flex: 2, child: Text(zone, style: const TextStyle(color: AppColors.darkGrey))),
          Expanded(flex: 2, child: _buildStatusSwitch(active)),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.darkGrey, size: 20), onPressed: () {}),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader(List<String> headers) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: const BoxDecoration(
        color: Color(0xFFF9FAFB),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(bottom: BorderSide(color: AppColors.lightGrey)),
      ),
      child: Row(
        children: headers.map((h) {
          int flex = h == 'ACCIONES' || h == 'FOTO' || h == 'ÍCONO' ? 1 : 2;
          return Expanded(
            flex: flex,
            child: Text(
              h,
              style: const TextStyle(color: AppColors.grey, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.5),
              textAlign: h == 'ACCIONES' ? TextAlign.right : TextAlign.left,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStatusSwitch(bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.green.withOpacity(0.1) : AppColors.lightGrey,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: active ? AppColors.green : AppColors.grey),
          ),
          const SizedBox(width: 8),
          Text(
            active ? 'Activo' : 'Agotado',
            style: TextStyle(color: active ? AppColors.greenDark : AppColors.darkGrey, fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
