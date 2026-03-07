import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import '../providers/product_provider.dart';
import '../data/models/product_model.dart';
import '../providers/order_provider.dart';
import '../data/models/order_model.dart';
import '../providers/table_provider.dart';
import '../data/models/table_model.dart';
import '../data/models/category_model.dart';
import '../core/app_colors.dart';
import '../providers/theme_provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/utils/image_utils.dart';

class WaiterScreen extends StatefulWidget {
  const WaiterScreen({super.key});

  @override
  State<WaiterScreen> createState() => _WaiterScreenState();
}

class _WaiterScreenState extends State<WaiterScreen> with TickerProviderStateMixin {
  int _selectedCategoryIndex = 0;
  String _selectedCategory = 'TODAS';
  String _searchQuery = '';
  TableModel? _selectedTable;
  bool _showMobileSearch = false;
  bool _isDelivery = false;      // Para llevar
  bool _isPopular = false;       // Filtro populares
  String? _customerName;         // Nombre del cliente (para llevar)

  late AnimationController _bgController;
  late Stream<DateTime> _timeStream;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();

    _timeStream = Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()).asBroadcastStream();
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  IconData _getCategoryIcon(String iconName) {
    final lower = iconName.toLowerCase();
    if (lower.contains('pizza')) return Icons.local_pizza_rounded;
    if (lower.contains('burger') || lower.contains('hamburguesa')) return Icons.lunch_dining_rounded;
    if (lower.contains('drink') || lower.contains('bebida')) return Icons.local_drink_rounded;
    if (lower.contains('pasta')) return Icons.dinner_dining_rounded;
    return Icons.fastfood_rounded;
  }

  void _addItem(ProductModel product, {String? variationName, double? variationPrice}) {
    // Buscar la categoría del producto para obtener la estación
    final cats = context.read<CategoryProvider>().categories;
    final category = cats.firstWhere(
      (c) => c.id == product.categoryId,
      orElse: () => CategoryModel(id: '', name: '', iconName: '', station: '1'),
    );
    final station = category.station;

    // Para llevar: no necesita mesa, pero sí nombre de cliente
    if (_isDelivery) {
      if (_customerName == null || _customerName!.isEmpty) {
        _showCustomerNameDialog();
        return;
      }
    } else if (_selectedTable == null) {
      // Modo mesa: requiere seleccionar mesa
      _showTableSelectionDialog();
      return;
    }

    if (product.variations.isNotEmpty && variationName == null) {
      _showVariationDialog(product);
      return;
    }

    context.read<OrderProvider>().addItem(
      product, 
      1, 
      variationName: variationName, 
      variationPrice: variationPrice,
      station: station,
    );
  }

  void _showVariationDialog(ProductModel product) {
    final isDark = context.read<ThemeProvider>().isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    showDialog(
      context: context,
      builder: (context) => _buildGlassDialog(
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
                Navigator.pop(context);
                _addItem(product, variationName: name, variationPrice: price);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showNotesDialog(OrderItem item) {
    final isDark = context.read<ThemeProvider>().isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    final TextEditingController notesController = TextEditingController(text: item.notes);
    showDialog(
      context: context,
      builder: (context) => _buildGlassDialog(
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
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context), 
                  child: Text('CANCELAR', style: TextStyle(color: textColor.withOpacity(0.4)))
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () {
                    context.read<OrderProvider>().updateItemNotes(item.productId, notesController.text, oldNotes: item.notes);
                    Navigator.pop(context);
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

  void _showTableSelectionDialog() {
    final isDark = context.read<ThemeProvider>().isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    showDialog(
      context: context,
      builder: (context) => _buildGlassDialog(
        title: 'SELECCIONAR MESA',
        content: Consumer2<TableProvider, OrderProvider>(
          builder: (context, provider, orderProv, _) {
            if (provider.isLoading) return const Center(child: CircularProgressIndicator(color: AppColors.red));
            final dialogWidth = MediaQuery.of(context).size.width * (MediaQuery.of(context).size.width < 600 ? 0.85 : 0.6);
            return SizedBox(
              width: dialogWidth,
              child: GridView.builder(
                shrinkWrap: true,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: provider.tables.length,
                itemBuilder: (context, index) {
                  final table = provider.tables[index];
                  final isSelected = _selectedTable?.id == table.id;
                  
                  final bool isWaitingPayment = orderProv.activeOrders.any(
                    (o) => o.tableId == table.id && o.status == 'waiting_payment'
                  );
                  final bool isPreparing = orderProv.activeOrders.any(
                    (o) => o.tableId == table.id && (o.status == 'pending' || o.status == 'preparing' || o.status == 'ready' || o.status == 'delivered')
                  );
                  
                  Color statusColor = isDark ? Colors.white.withOpacity(0.05) : Colors.white;
                  Color iconColor = isDark ? Colors.white38 : AppColors.darkGrey;
                  String statusLabel = 'LIBRE';
                  
                  if (isWaitingPayment) {
                    statusColor = AppColors.red.withOpacity(0.2);
                    iconColor = AppColors.red;
                    statusLabel = 'CUENTA';
                  } else if (isPreparing) {
                    statusColor = Colors.orange.withOpacity(0.2);
                    iconColor = Colors.orange;
                    statusLabel = 'OCUPADA';
                  } else {
                    statusColor = AppColors.green.withOpacity(0.15);
                    iconColor = AppColors.green;
                  }

                  if (isSelected) {
                    statusColor = AppColors.red;
                    iconColor = Colors.white;
                  }
                  
                  return GestureDetector(
                    onTap: () {
                      if (isPreparing || isWaitingPayment) {
                        Navigator.pop(context);
                        _showOccupiedTableOptions(table);
                      } else {
                        setState(() => _selectedTable = table);
                        Navigator.pop(context);
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isSelected ? AppColors.red : (isDark ? Colors.white.withOpacity(0.1) : AppColors.lightGrey.withOpacity(0.5)),
                          width: isSelected ? 2 : 1.5,
                        ),
                        boxShadow: isSelected ? [
                          BoxShadow(color: AppColors.red.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))
                        ] : [],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.table_bar_rounded, color: iconColor, size: 28),
                          const SizedBox(height: 4),
                          Text(
                            '${table.tableNumber}', 
                            style: TextStyle(
                              color: isSelected ? Colors.white : (isDark ? Colors.white : AppColors.darkGrey), 
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            )
                          ),
                          Text(
                            statusLabel, 
                            style: TextStyle(
                              color: isSelected ? Colors.white70 : iconColor.withOpacity(0.7), 
                              fontWeight: FontWeight.w900,
                              fontSize: 9,
                              letterSpacing: 0.5,
                            )
                          ),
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

  void _showOccupiedTableOptions(TableModel table) {
    showDialog(
      context: context,
      builder: (context) => _buildGlassDialog(
        title: 'MESA ${table.tableNumber} - GESTIÓN',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildOptionBtn(
              icon: Icons.add_circle_outline_rounded,
              label: 'AÑADIR EXTRAS / CONTINUAR',
              color: AppColors.red,
              onTap: () {
                setState(() => _selectedTable = table);
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 12),
            Consumer<OrderProvider>(
              builder: (context, orderProv, _) {
                final activeOrder = orderProv.activeOrders.firstWhere(
                  (o) => o.tableId == table.id && o.status != 'paid' && o.status != 'cancelled',
                  orElse: () => OrderModel(id: 'none', tableId: '', tableNumber: '', waiterId: '', waiterName: '', status: '', items: [], subtotal: 0, total: 0)
                );

                return Column(
                  children: [
                    _buildOptionBtn(
                      icon: Icons.receipt_long_rounded,
                      label: 'PEDIR CUENTA (CAJA)',
                      color: AppColors.green,
                      enabled: activeOrder.id != 'none' && activeOrder.status == 'delivered',
                      onTap: () {
                        Navigator.pop(context);
                        _requestAccount(activeOrder.id);
                      },
                    ),
                  ],
                );
              }
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionBtn({required IconData icon, required String label, required Color color, required VoidCallback onTap, bool enabled = true}) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: enabled ? onTap : null,
        icon: Icon(icon, size: 18, color: enabled ? Colors.white : Colors.white24),
        label: Text(label, style: TextStyle(color: enabled ? Colors.white : Colors.white24, fontWeight: FontWeight.bold, fontSize: 12)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(enabled ? 0.8 : 0.1),
          padding: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width > 1000;
    final themeProv = context.watch<ThemeProvider>();
    final isDark = themeProv.isDarkMode('waiter');

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020202) : const Color(0xFFF1F3F5),
      body: Stack(
        children: [
          if (isDark) _buildAnimatedBackground(),
          SafeArea(child: isDesktop ? _buildDesktopLayout() : _buildMobileLayout()),
        ],
      ),
      floatingActionButton: !isDesktop ? FloatingActionButton(
        backgroundColor: AppColors.red,
        onPressed: () => _showMobileCart(),
        child: Consumer<OrderProvider>(
          builder: (context, orderProv, _) {
            final count = orderProv.currentItems.fold<int>(0, (sum, item) => sum + item.quantity);
            if (count > 0) {
              return Badge(
                label: Text(count.toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.red)),
                backgroundColor: Colors.white,
                child: const Icon(Icons.shopping_cart_rounded, color: Colors.white, size: 26),
              );
            }
            return const Icon(Icons.shopping_cart_rounded, color: Colors.white, size: 26);
          },
        ),
      ) : null,
    );
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -200 + (100 * _bgController.value),
              left: -100 + (200 * (1 - _bgController.value)),
              child: _buildBlurCircle(600, AppColors.red.withOpacity(0.12)),
            ),
            Positioned(
              bottom: -250 + (150 * (1 - _bgController.value)),
              right: -150 + (250 * _bgController.value),
              child: _buildBlurCircle(700, Colors.indigo.withOpacity(0.08)),
            ),
            Container(color: Colors.black.withOpacity(0.7)),
          ],
        );
      },
    );
  }


  Widget _buildBlurCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color, blurRadius: 150, spreadRadius: 50),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        _buildSidebar(),
        Expanded(
          child: Column(
            children: [
              _buildTopHeader(isDesktop: true),
              Expanded(
                child: Row(
                  children: [
                    Expanded(flex: 5, child: _buildProductSection(isDesktop: true)),
                    Expanded(flex: 2, child: Consumer<OrderProvider>(builder: (context, order, _) => _buildOrderPanel(order))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildTopHeader(isDesktop: false),
        if (_showMobileSearch) Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: _buildSearchBox(isDesktop: false),
        ),
        _buildMobileCategoryBar(),
        Expanded(child: _buildProductSection(isDesktop: false)),
      ],
    );
  }

  Widget _buildSidebar() {
    final isDark = context.watch<ThemeProvider>().isDarkMode('waiter');
    return Container(
      width: 110,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.01) : Colors.white, 
        border: Border(right: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey.withOpacity(0.5))),
        boxShadow: !isDark ? [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)] : [],
      ),
      child: Column(
        children: [
          const SizedBox(height: 32),
          isDark 
            ? Image.asset('assets/images/Logo.png', height: 40)
            : Image.asset('assets/images/Logo.png', height: 40, color: AppColors.red), // Acento rojo en logo si es claro
          const SizedBox(height: 48),
          Expanded(child: _buildCategoryList(isVertical: true)),
        ],
      ),
    );
  }

  Widget _buildCategoryList({required bool isVertical}) {
    return Consumer<CategoryProvider>(
      builder: (context, provider, _) {
        final categories = provider.categories.where((c) => c.isActive).toList();
        return ListView.builder(
          scrollDirection: isVertical ? Axis.vertical : Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: isVertical ? 12 : 16, vertical: 8),
          itemCount: categories.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) return _buildCategoryPill(null, 'TODAS', isVertical);
            final cat = categories[i - 1];
            return _buildCategoryPill(cat, cat.name, isVertical);
          }
        );
      },
    );
  }

  Widget _buildCategoryPill(CategoryModel? category, String name, bool isVertical) {
    bool isSel = _selectedCategory == name;
    final themeProv = context.watch<ThemeProvider>();
    final isDark = themeProv.isDarkMode('waiter');
    
    return GestureDetector(
      onTap: () => setState(() { _selectedCategory = name; _isPopular = false; }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: EdgeInsets.only(
          right: isVertical ? 0 : 12, 
          bottom: isVertical ? 16 : 0,
          left: isVertical ? 10 : 0,
        ),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSel 
              ? AppColors.red.withOpacity(isDark ? 0.15 : 0.08) 
              : (isDark ? Colors.white.withOpacity(0.01) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSel ? AppColors.red : (isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey),
            width: isSel ? 2 : 1,
          ),
          boxShadow: isSel ? [
            BoxShadow(color: AppColors.red.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5))
          ] : [],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: isDark ? Colors.black26 : AppColors.background,
              ),
              clipBehavior: Clip.antiAlias,
              child: (category != null && category.imageUrl != null && category.imageUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: ImageUtils.getOptimizedUrl(category.imageUrl!, width: 100),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Center(child: CircularProgressIndicator(strokeWidth: 1, color: AppColors.red.withOpacity(0.2))),
                      errorWidget: (context, url, err) => Icon(_getCategoryIcon(name), color: isSel ? AppColors.red : (isDark ? Colors.white24 : Colors.black26), size: 20),
                    )
                  : Icon(_getCategoryIcon(name), color: isSel ? AppColors.red : (isDark ? Colors.white24 : Colors.black26), size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              name.toUpperCase(), 
              style: TextStyle(
                color: isSel ? (isDark ? Colors.white : AppColors.darkGrey) : (isDark ? Colors.white.withOpacity(0.35) : Colors.black38), 
                fontSize: 8, 
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileCategoryBar() {
    return Container(
      height: 100,
      padding: const EdgeInsets.only(top: 8),
      child: _buildCategoryList(isVertical: false),
    );
  }

  Widget _buildTopHeader({required bool isDesktop}) {
    return Container(
      height: isDesktop ? 90 : 80,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 20),
      child: Row(
        children: [
          if (isDesktop) _buildTitleInfo(true) else _buildTitleInfo(false),
          const Spacer(),
          if (isDesktop) _buildSearchBox() else IconButton(onPressed: () => setState(() => _showMobileSearch = !_showMobileSearch), icon: Icon(_showMobileSearch ? Icons.close : Icons.search, color: Colors.white24)),
          const SizedBox(width: 16),
          _buildUserActionMenu(),
        ],
      ),
    );
  }

  Widget _buildTitleInfo(bool isDesktop) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('KIMSA',
                  style: TextStyle(
                      color: textColor,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 12)),
              const SizedBox(width: 8),
              Flexible(
                child: StreamBuilder<DateTime>(
                  stream: _timeStream,
                  builder: (context, snapshot) {
                    final now = snapshot.data ?? DateTime.now();
                    return Text(
                      DateFormat('HH:mm:ss').format(now),
                      style: TextStyle(
                          color: textColor.withOpacity(0.4),
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                          letterSpacing: 1),
                    );
                  },
                ),
              ),
            ],
          ),
          Text(DateFormat('EEEE, d MMMM').format(DateTime.now()).toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: textColor.withOpacity(0.15),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2)),
        ],
      ),
    );
  }

  Widget _buildSearchBox({bool isDesktop = true}) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('waiter');
    return Container(
      width: isDesktop ? 300 : double.infinity,
      height: 48,
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05)),
      ),
      child: TextField(
        onChanged: (val) => setState(() => _searchQuery = val),
        style: TextStyle(color: isDark ? Colors.white : AppColors.headerDark, fontSize: 13, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          hintText: 'BUSCAR PRODUCTO...',
          hintStyle: TextStyle(color: isDark ? Colors.white.withOpacity(0.2) : Colors.black26, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1),
          prefixIcon: Icon(Icons.search, color: isDark ? Colors.white.withOpacity(0.3) : Colors.black26, size: 18),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildUserActionMenu() {
    final auth = context.read<AuthProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final name = auth.currentUserData?.name ?? 'MOZO';
    final isDark = themeProv.isDarkMode('waiter');
    final iconColor = isDark ? Colors.white24 : AppColors.darkGrey.withOpacity(0.3);

    return PopupMenuButton<int>(
      offset: const Offset(0, 50),
      color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.white10 : AppColors.lightGrey),
      ),
      itemBuilder: (context) => <PopupMenuEntry<int>>[
        PopupMenuItem<int>(
          value: 0,
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: TextStyle(color: isDark ? Colors.white : AppColors.darkGrey, fontWeight: FontWeight.bold)),
                        Text(auth.currentUserData?.email ?? '', style: TextStyle(color: isDark ? Colors.white24 : AppColors.grey, fontSize: 11)),
                      ],
                    ),
                  ),
                  Switch(
                    value: themeProv.isDarkMode('waiter'),
                    onChanged: (val) => themeProv.toggleTheme('waiter', val),
                    activeColor: AppColors.red,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(isDark ? 'MODO OSCURO ACTIVO' : 'MODO CLARO ACTIVO', 
                style: TextStyle(color: isDark ? AppColors.red : AppColors.grey, fontSize: 9, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<int>(
          value: 1,
          onTap: () => auth.logout().then((_) => Navigator.pushReplacementNamed(context, '/login')),
          child: Row(
            children: [
              const Icon(Icons.logout, color: AppColors.red, size: 18),
              const SizedBox(width: 12),
              Text('CERRAR SESIÓN', style: TextStyle(color: isDark ? Colors.white : AppColors.darkGrey, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.04) : Colors.white, 
          borderRadius: BorderRadius.circular(20), 
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey)
        ),
        child: Row(
          children: [
            CircleAvatar(radius: 14, backgroundColor: AppColors.red.withOpacity(0.2), child: Text(name[0].toUpperCase(), style: const TextStyle(color: AppColors.red, fontSize: 10, fontWeight: FontWeight.bold))),
            const SizedBox(width: 8),
            Icon(Icons.keyboard_arrow_down, color: iconColor, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildProductSection({required bool isDesktop}) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    // Estado de bloqueo mutuo
    final mesaActive = _selectedTable != null;
    final llevarActive = _isDelivery;
    // Uno activo bloquea al otro
    final mesaLocked = llevarActive;    // llevar activo → mesa bloqueada
    final llevarLocked = mesaActive;     // mesa activa → llevar bloqueado

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 20),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Row(
            children: [
              // ── Botón MESA ──
              GestureDetector(
                onTap: mesaLocked ? null : () {
                  if (mesaActive) {
                    // Deseleccionar mesa (toggled off)
                    setState(() => _selectedTable = null);
                  } else {
                    _showTableSelectionDialog();
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: mesaLocked
                        ? (isDark ? Colors.white.withOpacity(0.02) : Colors.grey.withOpacity(0.07))
                        : (mesaActive
                            ? AppColors.red.withOpacity(0.85)
                            : (isDark ? Colors.white.withOpacity(0.05) : Colors.white)),
                    borderRadius: BorderRadius.circular(12),
                    border: !mesaActive && !mesaLocked && !isDark
                        ? Border.all(color: AppColors.lightGrey)
                        : null,
                  ),
                  child: Row(children: [
                    Icon(Icons.table_bar,
                        color: mesaLocked
                            ? (isDark ? Colors.white12 : Colors.black12)
                            : (mesaActive || isDark ? Colors.white : AppColors.darkGrey),
                        size: 16),
                    const SizedBox(width: 8),
                    Text(
                      mesaActive ? 'MESA ${_selectedTable!.tableNumber}  ✕' : 'MESA',
                      style: TextStyle(
                          color: mesaLocked
                              ? (isDark ? Colors.white12 : Colors.black12)
                              : (mesaActive || isDark ? Colors.white : AppColors.darkGrey),
                          fontWeight: FontWeight.bold,
                          fontSize: 11),
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 10),
              // ── Botón PARA LLEVAR ──
              GestureDetector(
                onTap: llevarLocked ? null : _toggleDeliveryMode,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: llevarLocked
                        ? (isDark ? Colors.white.withOpacity(0.02) : Colors.grey.withOpacity(0.07))
                        : (llevarActive
                            ? Colors.orange.withOpacity(0.85)
                            : (isDark ? Colors.white.withOpacity(0.05) : Colors.white)),
                    borderRadius: BorderRadius.circular(12),
                    border: !llevarActive && !llevarLocked && !isDark
                        ? Border.all(color: AppColors.lightGrey)
                        : null,
                  ),
                  child: Row(children: [
                    Icon(Icons.shopping_bag_outlined,
                        color: llevarLocked
                            ? (isDark ? Colors.white12 : Colors.black12)
                            : (llevarActive ? Colors.white : (isDark ? Colors.white38 : AppColors.darkGrey.withOpacity(0.5))),
                        size: 16),
                    const SizedBox(width: 8),
                    Text(
                      llevarActive && _customerName != null ? '${_customerName!.toUpperCase()}  ✕' : 'LLEVAR',
                      style: TextStyle(
                          color: llevarLocked
                              ? (isDark ? Colors.white12 : Colors.black12)
                              : (llevarActive ? Colors.white : (isDark ? Colors.white38 : AppColors.darkGrey.withOpacity(0.5))),
                          fontWeight: FontWeight.bold,
                          fontSize: 11),
                    ),
                  ]),
                ),
              ),
              const SizedBox(width: 10),
              // ── Botón POPULARES ──
              GestureDetector(
                onTap: () => setState(() { 
                  _isPopular = !_isPopular; 
                  if (_isPopular) {
                    _selectedCategory = 'TODAS';
                    _selectedCategoryIndex = 0;
                  }
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: _isPopular
                        ? Colors.amber.withOpacity(0.85)
                        : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
                    borderRadius: BorderRadius.circular(12),
                    border: !_isPopular && !isDark
                        ? Border.all(color: AppColors.lightGrey)
                        : null,
                    boxShadow: _isPopular ? [BoxShadow(color: Colors.amber.withOpacity(0.3), blurRadius: 10)] : [],
                  ),
                  child: Row(children: [
                    Icon(Icons.local_fire_department_rounded,
                        color: _isPopular ? Colors.white : (isDark ? Colors.white38 : Colors.black38),
                        size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'POPULARES',
                      style: TextStyle(
                          color: _isPopular ? Colors.white : (isDark ? Colors.white38 : Colors.black38),
                          fontWeight: FontWeight.bold,
                          fontSize: 11),
                    ),
                  ]),
                ),
              ),
              const Spacer(),
              if (isDesktop) Consumer<CategoryProvider>(builder: (context, p, _) => Text(p.isLoading ? '' : p.categories[_selectedCategoryIndex].name.toUpperCase(), style: TextStyle(color: isDark ? Colors.white.withOpacity(0.03) : AppColors.red.withOpacity(0.12), fontSize: 40, fontWeight: FontWeight.w900))),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(child: _buildProductGrid(isDesktop: isDesktop)),
        ],
      ),
    );
  }

  void _toggleDeliveryMode() {
    if (_isDelivery) {
      // Desactivar modo llevar
      setState(() { _isDelivery = false; _customerName = null; });
    } else {
      // Activar modo llevar: pedir nombre
      _showCustomerNameDialog();
    }
  }

  void _showCustomerNameDialog() {
    final isDark = context.read<ThemeProvider>().isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    final controller = TextEditingController(text: _customerName);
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Nombre del cliente', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12)),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                style: TextStyle(color: textColor, fontSize: 18, fontWeight: FontWeight.bold),
                onChanged: (_) { if (error != null) setDs(() => error = null); },
                decoration: InputDecoration(
                  hintText: 'Ej: Javier',
                  hintStyle: TextStyle(color: textColor.withOpacity(0.2)),
                  filled: true,
                  fillColor: isDark ? Colors.white.withOpacity(0.04) : AppColors.background,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Colors.orange, width: 1.5)),
                ),
              ),
              if (error != null) Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text('CANCELAR', style: TextStyle(color: textColor.withOpacity(0.4)))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                final name = controller.text.trim();
                if (name.isEmpty) { setDs(() => error = 'Ingresa el nombre del cliente'); return; }
                setState(() { _isDelivery = true; _customerName = name; });
                Navigator.pop(ctx);
              },
              child: const Text('CONFIRMAR', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductGrid({required bool isDesktop}) {
    final products = context.watch<ProductProvider>().products;
    final catsProvider = context.watch<CategoryProvider>();
    List<ProductModel> filtered;
    
    if (_isPopular) {
      // Simulate popular: items marked as popular or just first 10
      filtered = products.where((p) => p.isAvailable && p.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
      filtered.sort((a, b) => b.price.compareTo(a.price)); // Fake sorting for "popular"
      filtered = filtered.take(10).toList();
    } else if (_selectedCategory == 'TODAS') {
      filtered = products.where((p) => p.isAvailable && p.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    } else {
      final activeCat = catsProvider.categories.firstWhere((c) => c.name == _selectedCategory, orElse: () => catsProvider.categories.first);
      filtered = products.where((p) => p.categoryId == activeCat.id && p.isAvailable && p.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }

    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isDesktop ? 3 : 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: isDesktop ? 0.8 : 0.68,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, i) => _buildProductCard(filtered[i]),
    );
  }

  Widget _buildProductCard(ProductModel p) {
    final themeProv = context.watch<ThemeProvider>();
    final isDark = themeProv.isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    final cardBg = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final cardBorder = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey.withOpacity(0.5);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: cardBg, 
        borderRadius: BorderRadius.circular(32), 
        border: Border.all(color: cardBorder, width: 1.5),
        boxShadow: isDark ? [
          BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 30, offset: const Offset(0, 15))
        ] : [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 8))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Section
                Expanded(
                  flex: 3,
                  child: Center(
                    child: Hero(
                      tag: 'prod_${p.id}', 
                      child: p.imageUrl.isNotEmpty 
                        ? CachedNetworkImage(
                            imageUrl: ImageUtils.getOptimizedUrl(p.imageUrl, width: 300),
                            fit: BoxFit.contain,
                            placeholder: (context, url) => Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red.withOpacity(0.3))),
                            errorWidget: (context, url, error) => Icon(Icons.restaurant, color: isDark ? Colors.white10 : Colors.black12, size: 40),
                          ) 
                        : Icon(Icons.restaurant, color: isDark ? Colors.white10 : Colors.black12, size: 40)
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Info Section
                Text(p.name.toUpperCase(), 
                  style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5), 
                  maxLines: 1, 
                  overflow: TextOverflow.ellipsis
                ),
                if (p.description.isNotEmpty)
                  Text(p.description,
                    style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 10, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const Spacer(),
                // Pricing & Variations
                if (p.variations.isEmpty)
                  Text('S/ ${p.price.toStringAsFixed(2)}', 
                    style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w900, fontSize: 18)
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: p.variations.take(2).map((v) {
                      final vName = v['name']?.toString().toUpperCase() ?? '';
                      final vPrice = (v['price'] as num?)?.toDouble() ?? 0.0;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$vName: S/ ${vPrice.toStringAsFixed(1)}',
                          style: const TextStyle(color: AppColors.red, fontSize: 8, fontWeight: FontWeight.w900),
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 16),
                // Premium Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => _addItem(p),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red, 
                      foregroundColor: Colors.white,
                      elevation: 10,
                      shadowColor: AppColors.red.withOpacity(0.4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: p.variations.isNotEmpty 
                      ? const Text('PERSONALIZAR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)) 
                      : const Icon(Icons.add_rounded, size: 24),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOrderPanel(OrderProvider order) {
    final bool isMobile = MediaQuery.of(context).size.width < 1000;
    final themeProv = context.watch<ThemeProvider>();
    final isDark = themeProv.isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    final panelBg = isDark ? Colors.white.withOpacity(0.03) : Colors.white;

    return Container(
      margin: isMobile ? EdgeInsets.zero : const EdgeInsets.only(right: 40, bottom: 40),
      decoration: BoxDecoration(
          color: panelBg,
          borderRadius: isMobile ? const BorderRadius.vertical(top: Radius.circular(32)) : BorderRadius.circular(24),
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey),
          boxShadow: isDark ? null : [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, -5))],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24), 
            child: Text('PEDIDO ACTUAL', 
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 12)
            )
          ),
          Divider(color: isDark ? Colors.white10 : AppColors.lightGrey, height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: order.currentItems.length,
              itemBuilder: (context, i) {
                final item = order.currentItems[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.02) : AppColors.background, 
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: isDark ? Colors.transparent : AppColors.lightGrey)
                  ),
                  child: ListTile(
                    dense: true,
                    onTap: () => _showNotesDialog(item),
                    title: Row(
                      children: [
                        Expanded(child: Text(item.productName.toUpperCase(), style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.bold))),
                        Icon(Icons.edit_note_rounded, color: item.notes != null && item.notes!.isNotEmpty ? AppColors.red : textColor.withOpacity(0.2), size: 18),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text('S/ ${item.unitPrice.toStringAsFixed(2)} x ${item.quantity}', style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 10)),
                        if (item.notes != null && item.notes!.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: AppColors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                            child: Text('"${item.notes}"', style: const TextStyle(color: AppColors.red, fontSize: 10, fontStyle: FontStyle.italic, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    trailing: GestureDetector(
                      onTap: () => order.removeItem(item.productId, notes: item.notes),
                      child: Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.red.withOpacity(isDark ? 0.1 : 0.05), 
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.remove_circle_outline, color: AppColors.red, size: 24),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                  children: [
                    Text('TOTAL', style: TextStyle(color: textColor.withOpacity(0.8), fontWeight: FontWeight.bold, fontSize: 10)), 
                    Text('S/ ${order.total.toStringAsFixed(2)}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 24))
                  ]
                ),
                const SizedBox(height: 20),
                if (order.currentItems.isNotEmpty)
                  SizedBox(
                    width: double.infinity, 
                    height: 54, 
                    child: ElevatedButton(
                      onPressed: () => _sendOrderToKitchen(order), 
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red, 
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
                      ), 
                      child: const Text('ENVIAR A COCINA', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5))
                    )
                  )
                else if (_selectedTable != null)
                  Consumer<OrderProvider>(
                    builder: (context, orderProv, _) {
                      final activeOrder = orderProv.activeOrders.firstWhere(
                        (o) => o.tableId == _selectedTable!.id && o.status == 'delivered',
                        orElse: () => OrderModel(id: 'none', tableId: '', tableNumber: '', waiterId: '', waiterName: '', status: '', items: [], subtotal: 0, total: 0)
                      );
                      
                      if (activeOrder.id != 'none') {
                        return SizedBox(
                          width: double.infinity, 
                          height: 54, 
                          child: ElevatedButton.icon(
                            onPressed: () => _requestAccount(activeOrder.id), 
                            icon: const Icon(Icons.receipt_long_rounded, color: Colors.white),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.green, 
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
                            ), 
                            label: const Text('PEDIR CUENTA / COBRAR', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1))
                          )
                        );
                      }
                      return const SizedBox();
                    }
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _sendOrderToKitchen(OrderProvider order) async {
    if (_isDelivery && (_customerName == null || _customerName!.isEmpty)) {
      _showCustomerNameDialog();
      return;
    }
    if (!_isDelivery && _selectedTable == null) {
      _showTableSelectionDialog();
      return;
    }
    try {
      final auth = context.read<AuthProvider>();
      await order.sendOrderToKitchen(
        // Para llevar: tableId/tableNumber con placeholder
        tableId: _isDelivery ? 'delivery' : _selectedTable!.id,
        tableNumber: _isDelivery ? 'TL' : _selectedTable!.tableNumber,
        waiterId: auth.currentUserData?.uid ?? '',
        waiterName: auth.currentUserData?.name ?? 'Mozo',
        isDelivery: _isDelivery,
        customerName: _customerName,
      );
      if (mounted) {
        setState(() { _isDelivery = false; _customerName = null; });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pedido enviado', style: TextStyle(fontWeight: FontWeight.bold)), backgroundColor: AppColors.green));
        final isMobile = MediaQuery.of(context).size.width < 1000;
        if (isMobile) Navigator.pop(context);
      }
    } catch(e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  void _requestAccount(String orderId) async {
    try {
      await context.read<OrderProvider>().requestAccount(orderId);
      if (mounted) {
        setState(() => _selectedTable = null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cuenta solicitada a Caja'),
            backgroundColor: AppColors.green,
            behavior: SnackBarBehavior.floating,
          )
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  void _showMobileCart() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F0F0F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Consumer<OrderProvider>(
          builder: (context, order, _) => SizedBox(
            height: MediaQuery.of(context).size.height * 0.7, 
            child: _buildOrderPanel(order)
          ),
        ),
      ),
    );
  }

  Widget _buildGlassDialog({required String title, required Widget content}) {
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
}
