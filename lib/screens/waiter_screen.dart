import 'dart:ui';
import 'dart:math' as math;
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
  String _selectedCategory = ''; // Removed TODAS
  String _searchQuery = '';
  TableModel? _selectedTable;
  bool _showMobileSearch = false;
  bool _isDelivery = false;      // Para llevar
  bool _isPopular = true;        // Filtro populares por defecto
  String? _customerName;         // Nombre del cliente (para llevar)
  final ScrollController _gridScrollController = ScrollController();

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
    _gridScrollController.dispose();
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

    // Lógica inteligente: Si el producto está en "Heredar (0)", buscamos palabras clave en el nombre
    String finalStation = station; // Por defecto lo que diga la categoría
    if (product.station != '0') {
      finalStation = product.station; // Si el administrador puso una fija, manda el producto
    }

    context.read<OrderProvider>().addItem(
      product, 
      1, 
      variationName: variationName, 
      variationPrice: variationPrice,
      station: finalStation,
    );
    
    // Notificación rápida
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.name} agregado', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
        backgroundColor: AppColors.green,
        duration: const Duration(milliseconds: 800),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      )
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
    showDialog(
      context: context,
      builder: (context) => _buildGlassDialog(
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
                  final isSelected = _selectedTable?.id == table.id;
                  final bool isWaitingPayment = orderProv.activeOrders.any(
                    (o) => o.tableId == table.id && o.status == 'waiting_payment'
                  );
                  final bool isPreparing = orderProv.activeOrders.any(
                    (o) => o.tableId == table.id && (o.status == 'pending' || o.status == 'preparing' || o.status == 'ready' || o.status == 'delivered')
                  );
                  
                  Color bgColor;
                  Color accentColor;
                  String statusLabel;
                  
                  if (isWaitingPayment) {
                    bgColor = AppColors.red.withOpacity(0.15);
                    accentColor = AppColors.red;
                    statusLabel = 'CUENTA';
                  } else if (isPreparing) {
                    bgColor = Colors.orange.withOpacity(0.15);
                    accentColor = Colors.orange;
                    statusLabel = 'OCUPADA';
                  } else {
                    bgColor = AppColors.green.withOpacity(0.1);
                    accentColor = AppColors.green;
                    statusLabel = 'LIBRE';
                  }
                  
                  if (isSelected) {
                    bgColor = AppColors.red;
                    accentColor = Colors.white;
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
                        color: bgColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? Colors.white24 : accentColor.withOpacity(0.3),
                          width: 1.5,
                        ),
                        boxShadow: isSelected ? [
                          BoxShadow(color: AppColors.red.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 6))
                        ] : [],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.table_restaurant_rounded, color: accentColor, size: 24),
                          const SizedBox(height: 6),
                          Text('${table.tableNumber}', 
                            style: TextStyle(
                              color: isSelected ? Colors.white : (isDark ? Colors.white : AppColors.headerDark), 
                              fontWeight: FontWeight.w900, 
                              fontSize: 18,
                              height: 1,
                            )
                          ),
                          const SizedBox(height: 4),
                          Text(statusLabel, 
                            style: TextStyle(
                              color: isSelected ? Colors.white70 : accentColor.withOpacity(0.8), 
                              fontWeight: FontWeight.w900, 
                              fontSize: 8, 
                              letterSpacing: 1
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
            // Deep Nebula Base
            Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.5,
                  colors: [
                    Color(0xFF0D0202),
                    Colors.black,
                  ],
                ),
              ),
            ),
            // Moving Light Orbs
            _buildBlurCircle(
              600, 
              AppColors.red.withOpacity(0.08),
              alignment: Alignment(-0.8, -0.5 + 0.2 * math.sin(_bgController.value * 2 * math.pi)),
            ),
            _buildBlurCircle(
              800, 
              const Color(0xFF4B0000).withOpacity(0.05),
              alignment: Alignment(0.8, 0.5 + 0.2 * math.cos(_bgController.value * 2 * math.pi)),
            ),
            // Subtle Grid or Grain could be added here
            Container(color: Colors.black.withOpacity(0.4)),
          ],
        );
      },
    );
  }

  Widget _buildBlurCircle(double size, Color color, {Alignment alignment = Alignment.center}) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color, blurRadius: 150, spreadRadius: 50),
          ],
        ),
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
                child: Icon(Icons.local_pizza_rounded, size: 38, color: isDark ? Colors.white.withOpacity(0.9) : AppColors.red),
              ),
              const SizedBox(height: 56),
              Expanded(child: _buildCategoryList(isVertical: true)),
            ],
          ),
        ),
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
          itemCount: categories.length,
          itemBuilder: (context, i) {
            final cat = categories[i];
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
      onTap: () => setState(() { 
        _selectedCategory = name; 
        _isPopular = false;
        if (_gridScrollController.hasClients) _gridScrollController.jumpTo(0);
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        margin: EdgeInsets.only(
          right: isVertical ? 0 : 12, 
          bottom: isVertical ? 16 : 4,
          left: isVertical ? 10 : 0,
        ),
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
              width: 42,
              height: 42,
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
            const SizedBox(height: 10),
            Text(
              name.toUpperCase(), 
              style: TextStyle(
                color: isSel ? (isDark ? Colors.white : AppColors.headerDark) : (isDark ? Colors.white.withOpacity(0.3) : Colors.black38), 
                fontSize: 9, 
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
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
      height: 110, // Slightly taller to prevent bottom overflow
      padding: const EdgeInsets.only(top: 8),
      child: _buildCategoryList(isVertical: false),
    );
  }

  Widget _buildTopHeader({required bool isDesktop}) {
    return Container(
      height: isDesktop ? 100 : null,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 40 : 20,
        vertical: isDesktop ? 0 : 16,
      ),
      child: Row(
        children: [
          _buildTitleInfo(isDesktop),
          const Spacer(),
          if (isDesktop) _buildSearchBox() else IconButton(
            onPressed: () => setState(() => _showMobileSearch = !_showMobileSearch), 
            icon: Icon(_showMobileSearch ? Icons.close : Icons.search, color: AppColors.red.withOpacity(0.6))
          ),
          const SizedBox(width: 24),
          _buildUserActionMenu(isDesktop),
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
          Text('K I M S A',
              style: TextStyle(
                  color: textColor,
                  fontSize: isDesktop ? 24 : 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4)),
          StreamBuilder<DateTime>(
            stream: _timeStream,
            builder: (context, snapshot) {
              final now = snapshot.data ?? DateTime.now();
              return Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      DateFormat('EEEE, d MMMM').format(now).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: textColor.withOpacity(0.25),
                          fontSize: isDesktop ? 10 : 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    DateFormat('HH:mm').format(now),
                    style: TextStyle(
                        color: AppColors.red.withOpacity(0.8),
                        fontWeight: FontWeight.w900,
                        fontSize: isDesktop ? 13 : 11,
                        letterSpacing: 1),
                  ),
                ],
              );
            },
          ),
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

  Widget _buildUserActionMenu(bool isDesktop) {
    final auth = context.read<AuthProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final name = auth.currentUserData?.name ?? 'MOZO';
    final isDark = themeProv.isDarkMode('waiter');
    final iconColor = isDark ? Colors.white24 : AppColors.darkGrey.withOpacity(0.3);

    return PopupMenuButton<int>(
      offset: const Offset(0, 56),
      color: isDark ? const Color(0xFF151515) : Colors.white,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey.withOpacity(0.5)),
      ),
      itemBuilder: (context) => <PopupMenuEntry<int>>[
        PopupMenuItem<int>(
          value: 0,
          enabled: false,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.red.withOpacity(0.1),
                  child: Text(name[0].toUpperCase(), style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.w900, fontSize: 16)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name.toUpperCase(), style: TextStyle(color: isDark ? Colors.white : AppColors.darkGrey, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5)),
                      Text(auth.currentUserData?.email ?? '', style: TextStyle(color: isDark ? Colors.white24 : AppColors.grey, fontSize: 10, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<int>(
          value: 1,
          child: ListTile(
            dense: true,
            leading: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: AppColors.red, size: 20),
            title: Text(isDark ? 'MODO CLARO' : 'MODO OSCURO', style: TextStyle(color: isDark ? Colors.white : AppColors.darkGrey, fontWeight: FontWeight.bold, fontSize: 13)),
            onTap: () {
              Navigator.pop(context);
              themeProv.toggleTheme('waiter', !isDark);
            },
          ),
        ),
        PopupMenuItem<int>(
          value: 2,
          onTap: () => auth.logout().then((_) => Navigator.pushReplacementNamed(context, '/login')),
          child: ListTile(
            dense: true,
            leading: const Icon(Icons.logout_rounded, color: AppColors.red, size: 20),
            title: const Text('CERRAR SESIÓN', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ),
      ],
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.white, 
          borderRadius: BorderRadius.circular(24), 
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey.withOpacity(0.8)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 15, offset: const Offset(0, 5))
          ],
        ),
        child: Row(
          children: [
            Hero(
              tag: 'user_avatar',
              child: CircleAvatar(
                radius: 16, 
                backgroundColor: AppColors.red.withOpacity(0.15), 
                child: Text(name[0].toUpperCase(), style: const TextStyle(color: AppColors.red, fontSize: 12, fontWeight: FontWeight.w900))
              ),
            ),
            const SizedBox(width: 10),
            if (isDesktop) Text(name.split(' ')[0], style: TextStyle(color: isDark ? Colors.white : AppColors.headerDark, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 0.5)),
            const SizedBox(width: 8),
            Icon(Icons.keyboard_arrow_down_rounded, color: iconColor, size: 20),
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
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
                  padding: EdgeInsets.symmetric(horizontal: isDesktop ? 20 : 14, vertical: 12),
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
                  padding: EdgeInsets.symmetric(horizontal: isDesktop ? 16 : 12, vertical: 12),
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
                  _isPopular = true; 
                  _selectedCategory = '';
                  if (_gridScrollController.hasClients) _gridScrollController.jumpTo(0);
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(horizontal: isDesktop ? 16 : 12, vertical: 12),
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
              if (isDesktop) ...[  
                const Spacer(),
                Align(
                  alignment: Alignment.centerRight,
                  child: Builder(
                    builder: (context) {
                      String categoryName = '';
                      if (_isPopular) {
                        categoryName = 'POPULARES';
                      } else {
                        categoryName = _selectedCategory.toUpperCase();
                      }

                      return Padding(
                        padding: const EdgeInsets.only(right: 32),
                        child: Text(
                          categoryName,
                          style: TextStyle(
                            color: isDark ? Colors.white.withOpacity(0.04) : AppColors.red.withOpacity(0.06), 
                            fontSize: 38, 
                            fontWeight: FontWeight.w900
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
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
      final paidOrders = context.read<OrderProvider>().paidOrders;
      final Map<String, int> productSales = {};
      for (final order in paidOrders) {
        for (final item in order.items) {
          productSales[item.productId] = (productSales[item.productId] ?? 0) + item.quantity;
        }
      }

      filtered = products.where((p) => p.isAvailable && p.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
      filtered.sort((a, b) {
        final salesA = productSales[a.id] ?? 0;
        final salesB = productSales[b.id] ?? 0;
        if (salesB == salesA) {
            // Tie breaker by name
            return a.name.compareTo(b.name);
        }
        return salesB.compareTo(salesA);
      });
      filtered = filtered.take(12).toList();
    } else {
      final activeCat = catsProvider.categories.firstWhere((c) => c.name == _selectedCategory, orElse: () => catsProvider.categories.first);
      filtered = products.where((p) => p.categoryId == activeCat.id && p.isAvailable && p.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.builder(
          controller: _gridScrollController,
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
    );
  }

  Widget _buildProductCard(ProductModel p) {
    final themeProv = context.watch<ThemeProvider>();
    final isDark = themeProv.isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.darkGrey;
    
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => _addItem(p),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.04) : Colors.white,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: isDark ? Colors.white.withOpacity(0.1) : AppColors.lightGrey.withOpacity(0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                blurRadius: 25,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Container(
                        margin: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          color: isDark ? Colors.black.withOpacity(0.2) : AppColors.background.withOpacity(0.5),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: p.imageUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: ImageUtils.getOptimizedUrl(p.imageUrl, width: 400),
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red.withOpacity(0.2))),
                                  errorWidget: (context, url, error) => Icon(Icons.restaurant_rounded, color: isDark ? Colors.white10 : Colors.black12, size: 40),
                                )
                              : Icon(Icons.restaurant_rounded, color: isDark ? Colors.white10 : Colors.black12, size: 40),
                        ),
                      ),
                    ),
                    if (_isPopular)
                      Positioned(
                        top: 20,
                        right: 20,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.amber, 
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.amber.withOpacity(0.4), blurRadius: 10)]
                          ),
                          child: const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 16),
                        ),
                      ),
                  ],
                ),
              ),
              
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name.toUpperCase(),
                      style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                        letterSpacing: 0.5,
                        height: 1.1,
                      ),
                    ),
                    if (p.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        p.description,
                        style: TextStyle(
                          color: textColor.withOpacity(0.5),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'AÑADIR AL PEDIDO',
                                style: TextStyle(
                                  color: textColor.withOpacity(0.2),
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: [
                                    if (p.variations.isEmpty)
                                      _buildPriceCapsule('', p.price, compact: true),
                                    if (p.variations.isNotEmpty)
                                      ...p.variations.map((v) => _buildPriceCapsule(v['name'], v['price'] as double, compact: true)),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.red, Color(0xFF8B0000)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(color: AppColors.red.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6))
                            ],
                          ),
                          child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderPanel(OrderProvider order) {
    final bool isMobile = MediaQuery.of(context).size.width < 1000;
    final themeProv = context.watch<ThemeProvider>();
    final isDark = themeProv.isDarkMode('waiter');
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      margin: isMobile ? EdgeInsets.zero : const EdgeInsets.only(right: 32, bottom: 32, top: 10),
      decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F0F0F).withOpacity(0.6) : Colors.white.withOpacity(0.8),
          borderRadius: isMobile ? const BorderRadius.vertical(top: Radius.circular(40)) : BorderRadius.circular(32),
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey.withOpacity(0.5), width: 1.5),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(isDark ? 0.4 : 0.08), blurRadius: 40, offset: const Offset(0, 20))
          ],
      ),
      child: ClipRRect(
        borderRadius: isMobile ? const BorderRadius.vertical(top: Radius.circular(40)) : BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.red.withOpacity(0.1), 
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.red.withOpacity(0.2)),
                      ),
                      child: const Icon(Icons.shopping_basket_rounded, color: AppColors.red, size: 20),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('TU PEDIDO', 
                          style: TextStyle(color: textColor, fontWeight: FontWeight.w900, letterSpacing: 3, fontSize: 13)
                        ),
                        Text('RESUMEN DE COMANDA', 
                          style: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.w700, letterSpacing: 1, fontSize: 9)
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey.withOpacity(0.5), height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: order.currentItems.length,
              itemBuilder: (context, i) {
                final item = order.currentItems[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.02) : AppColors.background.withOpacity(0.5), 
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey.withOpacity(0.3))
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    onTap: () => _showNotesDialog(item),
                    title: Row(
                      children: [
                        Expanded(child: Text(item.productName.toUpperCase(), style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.5))),
                        const SizedBox(width: 8),
                        if (item.notes != null && item.notes!.isNotEmpty)
                          const Icon(Icons.sticky_note_2_rounded, color: AppColors.red, size: 16)
                        else
                          Icon(Icons.add_comment_rounded, color: textColor.withOpacity(0.1), size: 16),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text('S/ ${item.unitPrice.toStringAsFixed(2)}', style: TextStyle(color: AppColors.red.withOpacity(0.8), fontSize: 11, fontWeight: FontWeight.w900)),
                            Text(' x ${item.quantity}', style: TextStyle(color: textColor.withOpacity(0.3), fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        if (item.notes != null && item.notes!.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.red.withOpacity(0.1), 
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.red.withOpacity(0.1))
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.info_outline_rounded, color: AppColors.red, size: 10),
                                const SizedBox(width: 6),
                                Flexible(child: Text(item.notes!, style: const TextStyle(color: AppColors.red, fontSize: 9, fontWeight: FontWeight.w800))),
                              ],
                            ),
                          ),
                      ],
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.black26 : Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: isDark ? Colors.white10 : AppColors.lightGrey.withOpacity(0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildQtyBtn(Icons.remove, () => order.removeItem(item.productId, notes: item.notes, productName: item.productName), isDark),
                          const SizedBox(width: 8),
                          Text('${item.quantity}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 14)),
                          const SizedBox(width: 8),
                          _buildQtyBtn(Icons.add, () => order.incrementItem(item.productId, notes: item.notes, productName: item.productName), isDark),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(24, 24, 24, isMobile ? 40 : 32),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.02) : Colors.white.withOpacity(0.5),
              border: Border(top: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey.withOpacity(0.5))),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween, 
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('TOTAL ESTIMADO', style: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 2)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.green, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Text('IVA INCLUIDO', style: TextStyle(color: AppColors.green.withOpacity(0.7), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
                          ],
                        ),
                      ],
                    ),
                    Text('S/ ${order.total.toStringAsFixed(2)}', 
                      style: TextStyle(
                        color: textColor, 
                        fontWeight: FontWeight.w900, 
                        fontSize: 32,
                        letterSpacing: -1,
                        shadows: isDark ? [Shadow(color: AppColors.red.withOpacity(0.3), blurRadius: 20)] : null,
                      )
                    )
                  ]
                ),
                const SizedBox(height: 24),
                if (order.currentItems.isNotEmpty)
                  Container(
                    width: double.infinity, 
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: const LinearGradient(
                        colors: [AppColors.red, Color(0xFF9B0000)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(color: AppColors.red.withOpacity(0.4), blurRadius: 25, offset: const Offset(0, 12))
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () => _sendOrderToKitchen(order), 
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))
                      ), 
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.local_fire_department_rounded, size: 22, color: Colors.white),
                          const SizedBox(width: 12),
                          Text('ENVIAR A COCINA'.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 14)),
                        ],
                      )
                    ),
                  )
                else
                  Text(
                    ' AGREGA PRODUCTOS PARA CONTINUAR',
                    style: TextStyle(color: textColor.withOpacity(0.15), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  ),
);
  }

  Widget _buildQtyBtn(IconData icon, VoidCallback onTap, bool isDark) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.05) : AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 16, color: AppColors.red),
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

  Widget _buildPriceCapsule(String label, double price, {bool compact = false}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: compact ? 3 : 5),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.4),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (label.isNotEmpty) ...[
                Text(
                  label.toUpperCase(), 
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: compact ? 7 : 8, letterSpacing: 0.8)
                ),
                const SizedBox(width: 6),
                Container(width: 1, height: compact ? 8 : 10, color: Colors.white24),
                const SizedBox(width: 6),
              ],
              Text(
                'S/ ${price.toStringAsFixed(2)}', 
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: compact ? 9 : 10.5)
              ),
            ],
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
