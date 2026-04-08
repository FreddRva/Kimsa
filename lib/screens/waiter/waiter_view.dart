import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:kimsa/providers/auth_provider.dart';
import 'package:kimsa/providers/category_provider.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/data/models/product_model.dart';
import 'package:kimsa/data/models/table_model.dart';

// Componentes modulares
import 'components/waiter_sidebar.dart';
import 'components/category_selector.dart';
import 'components/product_section.dart';
import 'components/order_summary_panel.dart';
import 'components/waiter_dialogs.dart';
import '../../widgets/sync_indicator.dart';

class WaiterView extends StatefulWidget {
  const WaiterView({super.key});

  @override
  State<WaiterView> createState() => _WaiterViewState();
}

class _WaiterViewState extends State<WaiterView> with TickerProviderStateMixin {
  String _selectedCategory = ''; 
  String _searchQuery = '';
  TableModel? _selectedTable;
  bool _showMobileSearch = false;
  bool _isDelivery = false;      
  bool _isPopular = true;        
  String? _customerName;         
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

  // --- Lógica de Estado ---

  void _addItem(ProductModel product, {String? variationName, double? variationPrice}) {
    final cats = context.read<CategoryProvider>().categories;
    final category = cats.firstWhere(
      (c) => c.id == product.categoryId,
      orElse: () => cats.first,
    );
    final station = category.station;

    if (_isDelivery && (_customerName == null || _customerName!.isEmpty)) {
      _showCustomerNameDialog();
      return;
    } else if (!_isDelivery && _selectedTable == null) {
      _showTableSelectionDialog();
      return;
    }

    if (product.variations.isNotEmpty && variationName == null) {
      WaiterDialogs.showVariationDialog(context, product, _addItem);
      return;
    }

    String finalStation = product.station != '0' ? product.station : station;

    context.read<OrderProvider>().addItem(
      product, 1, 
      variationName: variationName, 
      variationPrice: variationPrice,
      station: finalStation,
    );
    
    _showQuickNotification('${product.name} agregado');
  }

  void _showQuickNotification(String message) {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          backgroundColor: AppColors.green,
          duration: const Duration(milliseconds: 800),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        )
      );
    });
  }

  void _showTableSelectionDialog() {
    WaiterDialogs.showTableSelectionDialog(
      context, 
      _selectedTable, 
      (table) => setState(() => _selectedTable = table),
      (table) => _showOccupiedTableOptions(table),
    );
  }

  void _showOccupiedTableOptions(TableModel table) {
    setState(() => _selectedTable = table);
    _showQuickNotification('Continuando pedido en Mesa ${table.tableNumber}');
  }

  void _showCustomerNameDialog() {
    WaiterDialogs.showCustomerNameDialog(
      context, 
      _customerName, 
      (name) => setState(() { _isDelivery = true; _customerName = name; })
    );
  }

  void _resetTable() => setState(() => _selectedTable = null);
  void _resetDelivery() => setState(() { _isDelivery = false; _customerName = null; });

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
        tableId: _isDelivery ? 'delivery' : _selectedTable!.id,
        tableNumber: _isDelivery ? 'TL' : _selectedTable!.tableNumber,
        waiterId: auth.currentUserData?.uid ?? '',
        waiterName: auth.currentUserData?.name ?? 'Mozo',
        isDelivery: _isDelivery,
        customerName: _customerName,
      );
      if (mounted) {
        setState(() { _isDelivery = false; _customerName = null; _selectedTable = null; });
        _showQuickNotification('Pedido enviado con éxito');
        if (MediaQuery.sizeOf(context).width < 1000) Navigator.pop(context);
      }
    } catch(e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  // --- Construcción de UI ---

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width > 1000;
    final isDark = context.watch<ThemeProvider>().isDarkMode('waiter');

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020202) : const Color(0xFFF1F3F5),
      body: Stack(
        children: [
          if (isDark) _buildAnimatedBackground(),
          SafeArea(child: isDesktop ? _buildDesktopLayout() : _buildMobileLayout()),
        ],
      ),
      floatingActionButton: !isDesktop ? _buildMobileFab() : null,
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        WaiterSidebar(
          selectedCategory: _selectedCategory,
          onCategorySelected: (cat) => setState(() { _selectedCategory = cat; _isPopular = false; }),
          onResetPopular: () => setState(() => _isPopular = false),
        ),
        Expanded(
          child: Column(
            children: [
              _buildTopHeader(isDesktop: true),
              Expanded(
                child: Row(
                  children: [
                    Expanded(
                      flex: 5, 
                      child: ProductSection(
                        isDesktop: true, isDark: true,
                        selectedTable: _selectedTable, isDelivery: _isDelivery,
                        customerName: _customerName, isPopular: _isPopular,
                        searchQuery: _searchQuery, selectedCategory: _selectedCategory,
                        gridScrollController: _gridScrollController,
                        onShowTableSelection: _showTableSelectionDialog,
                        onToggleDeliveryMode: () => setState(() { _isDelivery = !_isDelivery; if (!_isDelivery) _customerName = null; }),
                        onResetTable: _resetTable,
                        onResetDelivery: _resetDelivery,
                        onSetPopular: () => setState(() { _isPopular = true; _selectedCategory = ''; }),
                        onAddItem: _addItem, 
                        onShowProductDetails: (p) => WaiterDialogs.showProductDetails(context, p, _addItem),
                        onSearchChanged: (val) => setState(() => _searchQuery = val),
                      )
                    ),
                    Expanded(
                      flex: 2, 
                      child: Consumer<OrderProvider>(
                        builder: (context, order, _) => OrderSummaryPanel(
                          orderProvider: order, isMobile: false,
                          onShowNotes: (item) => WaiterDialogs.showNotesDialog(context, item),
                          onSendOrder: () => _sendOrderToKitchen(order),
                        )
                      )
                    ),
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
          child: _buildSearchBox(isDark: true),
        ),
        SizedBox(
          height: 125,
          child: CategorySelector(
            selectedCategory: _selectedCategory,
            onCategorySelected: (cat) => setState(() { _selectedCategory = cat; _isPopular = false; }),
            onResetPopular: () => setState(() => _isPopular = false),
          ),
        ),
        Expanded(
          child: ProductSection(
            isDesktop: false, isDark: true,
            selectedTable: _selectedTable, isDelivery: _isDelivery,
            customerName: _customerName, isPopular: _isPopular,
            searchQuery: _searchQuery, selectedCategory: _selectedCategory,
            gridScrollController: _gridScrollController,
            onShowTableSelection: _showTableSelectionDialog,
            onToggleDeliveryMode: () => setState(() { _isDelivery = !_isDelivery; if (!_isDelivery) _customerName = null; }),
            onResetTable: _resetTable,
            onResetDelivery: _resetDelivery,
            onSetPopular: () => setState(() { _isPopular = true; _selectedCategory = ''; }),
            onAddItem: _addItem, 
            onShowProductDetails: (p) => WaiterDialogs.showProductDetails(context, p, _addItem),
            onSearchChanged: (val) => setState(() => _searchQuery = val),
          )
        ),
      ],
    );
  }

  Widget _buildTopHeader({required bool isDesktop}) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('waiter');
    final headerBg = isDark ? Colors.black.withOpacity(0.4) : Colors.white.withOpacity(0.8);
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      height: isDesktop ? 100 : 80,
      padding: EdgeInsets.symmetric(horizontal: isDesktop ? 40 : 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: headerBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            _buildTitleInfo(isDesktop),
            const SizedBox(width: 8),
            Flexible(child: SyncIndicator(isDark: true)),
            const Spacer(),
            if (isDesktop) _buildSearchBox(isDark: true) else IconButton(
              onPressed: () => setState(() => _showMobileSearch = !_showMobileSearch), 
              icon: Icon(_showMobileSearch ? Icons.close : Icons.search, color: textColor.withOpacity(0.4), size: 20)
            ),
            SizedBox(width: isDesktop ? 24 : 8),
            _buildUserActionMenu(isDesktop),
          ],
        ),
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
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: TextStyle(color: textColor, fontSize: isDesktop ? 22 : 16, fontWeight: FontWeight.w900, letterSpacing: isDesktop ? 4 : 2)),
          const SizedBox(height: 2),
          StreamBuilder<DateTime>(
            stream: _timeStream,
            builder: (context, snapshot) {
              final now = snapshot.data ?? DateTime.now();
              return FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(DateFormat(isDesktop ? 'EEEE, d MMMM, HH:mm' : 'EEE, d MMM, HH:mm').format(now).toUpperCase(), 
                  style: TextStyle(color: textColor.withOpacity(0.25), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1)),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBox({required bool isDark}) {
    return Container(
      width: 300, height: 48,
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.02), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.08))),
      child: TextField(
        onChanged: (val) => setState(() => _searchQuery = val),
        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
        decoration: InputDecoration(
          hintText: 'BUSCAR PRODUCTO...',
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1),
          prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.3), size: 18),
          border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _buildUserActionMenu(bool isDesktop) {
    final auth = context.read<AuthProvider>();
    final name = auth.currentUserData?.name ?? 'MOZO';

    return PopupMenuButton<int>(
      offset: const Offset(0, 56), color: const Color(0xFF151515), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: Colors.white10)),
      itemBuilder: (context) => [
        PopupMenuItem(enabled: false, child: Text(name.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
        const PopupMenuDivider(),
        PopupMenuItem(onTap: () => auth.logout().then((_) => Navigator.pushReplacementNamed(context, '/login')), child: const ListTile(dense: true, leading: Icon(Icons.logout, color: AppColors.red), title: Text('CERRAR SESIÓN', style: TextStyle(color: AppColors.red)))),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        constraints: BoxConstraints(maxWidth: isDesktop ? 200 : 120),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white.withOpacity(0.08))),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(radius: 16, backgroundColor: AppColors.red.withOpacity(0.15), child: Text(name[0].toUpperCase(), style: const TextStyle(color: AppColors.red, fontSize: 12, fontWeight: FontWeight.w900))), 
            if (isDesktop) ...[
              const SizedBox(width: 10), 
              Flexible(child: Text(name.split(' ')[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12), overflow: TextOverflow.ellipsis)), 
              const SizedBox(width: 8), 
              const Icon(Icons.keyboard_arrow_down, color: Colors.white24, size: 20)
            ]
          ]
        ),
      ),
    );
  }

  Widget _buildMobileFab() {
    return FloatingActionButton(
      backgroundColor: AppColors.red,
      onPressed: () => showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (context) => Consumer<OrderProvider>(builder: (context, order, _) => OrderSummaryPanel(orderProvider: order, isMobile: true, onShowNotes: (item) => WaiterDialogs.showNotesDialog(context, item), onSendOrder: () => _sendOrderToKitchen(order)))),
      child: Consumer<OrderProvider>(builder: (context, order, _) {
        final count = order.currentItems.fold<int>(0, (sum, item) => sum + item.quantity);
        return Badge(label: Text('$count'), isLabelVisible: count > 0, child: const Icon(Icons.shopping_cart, color: Colors.white));
      }),
    );
  }

  Widget _buildAnimatedBackground() => Positioned.fill(child: Image.asset('assets/images/FondoMozo.png', fit: BoxFit.cover, color: Colors.black.withOpacity(0.8), colorBlendMode: BlendMode.darken));
}
