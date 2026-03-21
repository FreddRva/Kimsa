import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../providers/table_provider.dart';
import '../providers/theme_provider.dart';
import '../data/models/order_model.dart';
import '../services/printing_service.dart';
import '../providers/config_provider.dart';

class CashierScreen extends StatefulWidget {
  const CashierScreen({super.key});

  @override
  State<CashierScreen> createState() => _CashierScreenState();
}

class _CashierScreenState extends State<CashierScreen> with TickerProviderStateMixin {
  int _selectedTabIndex = 0;
  int _selectedPaymentIndex = 0;
  String? _selectedOrderId;
  String _filter = 'TODAS';
  String _historyFilter = 'Todos';

  late AnimationController _bgController;
  late Stream<DateTime> _timeStream;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();

    _timeStream = Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()).asBroadcastStream();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OrderProvider>().setKitchenPrintingEnabled(true);
      }
      _selectFirstOrder();
    });
  }

  void _selectFirstOrder() {
    final activeOrders = context.read<OrderProvider>().activeOrders;
    if (activeOrders.isNotEmpty) {
      try {
        setState(() {
          _selectedOrderId = activeOrders.firstWhere((o) => o.status == 'delivered').id;
        });
      } catch (_) {
        setState(() {
          _selectedOrderId = activeOrders.first.id;
        });
      }
    }
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bool isMobile = size.width < 900;
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020202) : AppColors.background,
      body: Stack(
        children: [
          _buildThemedBackground(isDark),
          SafeArea(
            child: Column(
              children: [
                _buildTopHeader(isMobile),
                if (isMobile) _buildSubNavbar(true),
                Expanded(
                  child: _buildMainContent(isMobile),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemedBackground(bool isDark) {
    if (!isDark) return Container(color: AppColors.background);
    
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) => Stack(
        children: [
          Positioned(
            top: -200 + (100 * _bgController.value),
            left: -100 + (200 * (1 - _bgController.value)),
            child: _buildBlurCircle(800, AppColors.red.withOpacity(0.04)),
          ),
          Positioned(
            bottom: -300 + (150 * (1 - _bgController.value)),
            right: -200 + (250 * _bgController.value),
            child: _buildBlurCircle(900, AppColors.green.withOpacity(0.03)),
          ),
          Container(color: Colors.black.withOpacity(0.85)),
        ],
      ),
    );
  }

  Widget _buildBlurCircle(double size, Color color) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle, 
        boxShadow: [
          BoxShadow(
            color: color, 
            blurRadius: 150, 
            spreadRadius: 80
          )
        ]
      ),
    );
  }

  Widget _buildTopHeader(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    return Container(
      height: isMobile ? 70 : 90,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 32),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.4) : Colors.white.withOpacity(0.8),
      ),
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Row(
            children: [
              _buildBranding(isMobile),
              if (!isMobile) ...[
                const SizedBox(width: 40),
                _buildSubNavbar(false),
              ],
              const Spacer(),
              _buildUserActionMenu(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBranding(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.red, Color(0xFF920000)]),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: AppColors.red.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]
              ),
              child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Text('KIMSA',
                style: TextStyle(
                    color: textColor,
                    fontSize: isMobile ? 18 : 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2)),
          ],
        ),
      ],
    );
  }

  Widget _buildSubNavbar(bool isMobile) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: isMobile ? 8 : 0),
        child: Row(
          children: [
            _buildNavButton(0, 'VENTAS', Icons.auto_awesome_mosaic_rounded, isMobile),
            const SizedBox(width: 8),
            _buildNavButton(1, 'HISTORIAL', Icons.history_rounded, isMobile),
            const SizedBox(width: 8),
            _buildNavButton(2, 'CAJA CHICA', Icons.analytics_rounded, isMobile),
          ],
        ),
      ),
    );
  }

  Widget _buildNavButton(int index, String label, IconData icon, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    bool isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTabIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected 
              ? (isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.05))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon, 
              color: isSelected ? AppColors.red : textColor.withOpacity(0.4), 
              size: 18
            ),
            const SizedBox(width: 10),
            Text(
              label, 
              style: TextStyle(
                color: isSelected ? textColor : textColor.withOpacity(0.4), 
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600, 
                fontSize: 11, 
                letterSpacing: 1,
              )
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserActionMenu() {
    final auth = context.read<AuthProvider>();
    final name = auth.currentUserData?.name ?? 'CAJERO';
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return PopupMenuButton<int>(
      offset: const Offset(0, 50),
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05)),
      ),
      itemBuilder: (context) => <PopupMenuEntry<int>>[
        PopupMenuItem<int>(
          value: 0,
          enabled: false,
          child: Consumer<ThemeProvider>(
            builder: (context, themeProv, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 13)),
                          Text(auth.currentUserData?.email ?? '', style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 10)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: themeProv.isDarkMode('cashier'),
                        onChanged: (val) => themeProv.toggleTheme('cashier', val),
                        activeColor: AppColors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<int>(
          value: 1,
          onTap: () => auth.logout().then((_) => Navigator.pushReplacementNamed(context, '/login')),
          child: Row(
            children: [
              const Icon(Icons.logout_rounded, color: AppColors.red, size: 16),
              const SizedBox(width: 12),
              Text('CERRAR SESIÓN', style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.03), 
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.green, Color(0xFF1B5E20)]),
                shape: BoxShape.circle,
              ),
              child: Center(child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
            ),
            const SizedBox(width: 10),
            Icon(Icons.keyboard_arrow_down_rounded, color: textColor.withOpacity(0.3), size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent(bool isMobile) {
    switch (_selectedTabIndex) {
      case 0: return _buildActivePaymentsContent(isMobile);
      case 1: return _buildHistoryContent();
      case 2: return _buildReconciliationContent();
      default: return const SizedBox();
    }
  }

  Widget _buildActivePaymentsContent(bool isMobile) {
    if (isMobile) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            SizedBox(height: 320, child: _buildActiveTablesList(true)),
            const SizedBox(height: 16),
            _buildPaymentDetailPanel(true, isStandalone: true),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 5, child: _buildActiveTablesList(false)),
          const SizedBox(width: 32),
          Expanded(flex: 3, child: _buildPaymentDetailPanel(false, isStandalone: false)),
        ],
      ),
    );
  }

  Widget _buildActiveTablesList(bool isMobile) {
    final activeOrders = context.watch<OrderProvider>().activeOrders;
    List<OrderModel> filtered = List.from(activeOrders);
    
    filtered.sort((a, b) {
      bool aWaiting = a.status == 'waiting_payment';
      bool bWaiting = b.status == 'waiting_payment';
      if (aWaiting && !bWaiting) return -1;
      if (!aWaiting && bWaiting) return 1;
      return 0;
    });

    if (_filter == 'CUENTAS') filtered = filtered.where((o) => o.status == 'waiting_payment').toList();
    if (_filter == 'SALÓN') filtered = filtered.where((o) => !o.isDelivery && o.status != 'waiting_payment').toList();
    if (_filter == 'PARA LLEVAR') filtered = filtered.where((o) => o.isDelivery && o.status != 'waiting_payment').toList();

    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.white, 
        borderRadius: BorderRadius.circular(24), 
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05)), 
      ),
      child: Column(
        children: [
          _buildPanelHeader('CUENTAS ACTIVAS', _buildFilterChips(isMobile), isMobile),
          Expanded(
            child: filtered.isEmpty 
              ? _buildEmptyState(Icons.receipt_rounded, 'No hay mesas activas')
              : ListView.builder(
                  padding: EdgeInsets.all(isMobile ? 12 : 20),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) => _buildOrderRow(filtered[i]),
                  physics: const BouncingScrollPhysics(),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderRow(OrderModel order) {
    final themeProv = context.watch<ThemeProvider>();
    final isDark = themeProv.isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final isSelected = order.id == _selectedOrderId;
    
    final displayName = order.isDelivery
        ? (order.customerName ?? 'Para Llevar')
        : 'Mesa ${order.tableNumber}';
    
    return GestureDetector(
      onTap: () => setState(() => _selectedOrderId = order.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? (isDark ? Colors.white.withOpacity(0.08) : Colors.white) 
              : (isDark ? Colors.white.withOpacity(0.03) : Colors.white.withOpacity(0.5)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected 
                ? AppColors.red.withOpacity(0.8) 
                : (isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05)),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected ? [
            BoxShadow(color: AppColors.red.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 8))
          ] : [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5, offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.red.withOpacity(0.1) : (isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03)),
                borderRadius: BorderRadius.circular(14)
              ),
              child: Icon(
                order.isDelivery ? Icons.shopping_bag_rounded : Icons.table_restaurant_rounded, 
                color: isSelected ? AppColors.red : textColor.withOpacity(0.4), 
                size: 20
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName.toUpperCase(), 
                    style: TextStyle(
                      color: textColor, 
                      fontWeight: FontWeight.w900, 
                      fontSize: 14,
                      letterSpacing: 0.5,
                    )
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        'ATENDIDO POR:', 
                        style: TextStyle(color: textColor.withOpacity(0.2), fontSize: 8, fontWeight: FontWeight.w900)
                      ),
                      const SizedBox(width: 6),
                      Text(
                        order.waiterName.toUpperCase(), 
                        style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 9, fontWeight: FontWeight.w800)
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'S/ ${order.total.toStringAsFixed(2)}', 
                  style: TextStyle(
                    color: isSelected ? AppColors.red : textColor, 
                    fontWeight: FontWeight.w900, 
                    fontSize: 16,
                  )
                ),
                _buildStatusChip(order.status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color = Colors.blueGrey;
    String text = 'PENDIENTE'; 
    if (status == 'waiting_payment') { color = AppColors.green; text = 'ESPERANDO PAGO'; }
    else if (status == 'delivered') { color = Colors.blue; text = 'CONSUMIENDO'; }
    else if (status == 'ready') { color = Colors.orange; text = 'POR ENTREGAR'; }
    else if (status == 'preparing') { color = Colors.deepOrange; text = 'EN COCINA'; }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1), 
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text, 
        style: TextStyle(color: color, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 0.5)
      ),
    );
  }

  Widget _buildPaymentDetailPanel(bool isMobile, {required bool isStandalone}) {
    final activeOrders = context.watch<OrderProvider>().activeOrders;
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    if (_selectedOrderId == null || !activeOrders.any((o) => o.id == _selectedOrderId)) {
      return Container(
        height: isStandalone ? 200 : null,
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.02) : Colors.white, 
          borderRadius: BorderRadius.circular(28), 
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05)), 
        ),
        child: _buildEmptyState(Icons.ads_click_rounded, 'Selecciona una mesa'),
      );
    }

    final order = activeOrders.firstWhere((o) => o.id == _selectedOrderId);
    
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.white, 
        borderRadius: BorderRadius.circular(28), 
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05)), 
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05))),
            ),
            child: Row(
              children: [
                Icon(Icons.receipt_long_rounded, color: AppColors.red.withOpacity(0.6), size: 20),
                const SizedBox(width: 12),
                Text(
                  'DETALLE DE CUENTA', 
                  style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.5)
                ),
              ],
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  for (var item in order.items) ...[
                    _buildReceiptLine(item, isMobile),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),

          _buildPaymentActionSection(order, isMobile),
        ],
      ),
    );
  }

  Widget _buildReceiptLine(OrderItem item, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text('${item.quantity}x', style: TextStyle(color: textColor.withOpacity(0.5), fontWeight: FontWeight.w900, fontSize: 11)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            item.productName.toUpperCase(), 
            style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5)
          )
        ),
        Text(
          'S/ ${item.totalItemPrice.toStringAsFixed(2)}', 
          style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w900)
        ),
      ],
    );
  }

  Widget _buildPaymentActionSection(OrderModel order, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final bool canPay = order.status == 'waiting_payment' || order.status == 'ready' || order.status == 'delivered';

    return Container(
      padding: EdgeInsets.all(isMobile ? 20 : 32),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02), 
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        border: Border(
           top: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey)
        )
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL A COBRAR', 
                style: TextStyle(
                  color: textColor.withOpacity(0.35), 
                  fontWeight: FontWeight.w900, 
                  fontSize: 10, 
                  letterSpacing: 2
                )
              ),
              Text(
                'S/ ${order.total.toStringAsFixed(2)}', 
                style: TextStyle(
                  color: canPay ? AppColors.green : textColor, 
                  fontWeight: FontWeight.w900, 
                  fontSize: isMobile ? 28 : 40,
                  letterSpacing: -1,
                )
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _buildMethodBtn(0, Icons.payments_rounded, 'EFECTIVO', isMobile, AppColors.green),
              const SizedBox(width: 8),
              _buildMethodBtn(1, Icons.credit_card_rounded, 'TARJETA', isMobile, Colors.blue),
              const SizedBox(width: 8),
              _buildMethodBtn(2, Icons.qr_code_rounded, 'YAPE', isMobile, Colors.purple),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity, height: isMobile ? 60 : 70,
            child: ElevatedButton(
              onPressed: canPay ? () => _showPaymentOptions(order) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: canPay ? AppColors.green : (isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey), 
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(canPay ? Icons.check_circle_outline_rounded : Icons.lock_outline_rounded, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    canPay 
                      ? 'REALIZAR COBRO' 
                      : (order.status == 'preparing' ? 'EN PREPARACIÓN' : 'ESPERANDO...'), 
                    style: TextStyle(
                      fontWeight: FontWeight.w900, 
                      letterSpacing: 1.5, 
                      fontSize: isMobile ? 14 : 16
                    )
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentOptions(OrderModel order) {
    final isDark = context.read<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final methods = ['Efectivo', 'Tarjeta', 'Yape'];
    final method = methods[_selectedPaymentIndex];

    String docType = 'Boleta';
    final docController = TextEditingController();
    final nameController = TextEditingController(text: order.customerName ?? '');

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => _buildGlassDialog(
          title: 'OPCIONES DE COBRO',
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('MESA ${order.tableNumber}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 24)),
                const SizedBox(height: 8),
                Text('TOTAL: S/ ${order.total.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w900, fontSize: 32)),
                const SizedBox(height: 12),
                
                Row(
                  children: [
                    _docTypeChoice('Boleta', docType, (v) => setDialogState(() => docType = v), isDark),
                    const SizedBox(width: 12),
                    _docTypeChoice('Factura', docType, (v) => setDialogState(() => docType = v), isDark),
                  ],
                ),
                const SizedBox(height: 16),

                TextField(
                  controller: docController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: textColor, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: docType == 'Boleta' ? 'DNI (Opcional)' : 'RUC del Cliente',
                    labelStyle: TextStyle(color: textColor.withOpacity(0.5)),
                    prefixIcon: Icon(Icons.badge_outlined, color: AppColors.red.withOpacity(0.5)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                
                TextField(
                  controller: nameController,
                  style: TextStyle(color: textColor, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Nombre o Razón Social',
                    labelStyle: TextStyle(color: textColor.withOpacity(0.5)),
                    prefixIcon: Icon(Icons.business_outlined, color: AppColors.red.withOpacity(0.5)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),

                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: textColor.withOpacity(0.05), borderRadius: BorderRadius.circular(8)),
                  child: Text('MÉTODO DE PAGO: $method', style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () { 
                      _processPayment(
                        order, 
                        method, 
                        printReceipt: true,
                        docType: docType,
                        docNumber: docController.text.trim(),
                        custName: nameController.text.trim(),
                      ); 
                      Navigator.pop(context); 
                    }, 
                    icon: const Icon(Icons.print_rounded, size: 18),
                    label: const Text('COBRAR E IMPRIMIR'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.all(22), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 2),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () { 
                      _processPayment(
                        order, 
                        method, 
                        printReceipt: false,
                        docType: docType,
                        docNumber: docController.text.trim(),
                        custName: nameController.text.trim(),
                      ); 
                      Navigator.pop(context); 
                    }, 
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                    label: const Text('COBRAR SIN IMPRIMIR'),
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.green, width: 2), padding: const EdgeInsets.all(22), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), foregroundColor: AppColors.green),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _docTypeChoice(String label, String current, Function(String) onSelect, bool isDark) {
    bool isSel = label == current;
    return Expanded(
      child: InkWell(
        onTap: () => onSelect(label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSel ? AppColors.red.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isSel ? AppColors.red : (isDark ? Colors.white10 : Colors.black12)),
          ),
          child: Center(
            child: Text(label.toUpperCase(), style: TextStyle(color: isSel ? AppColors.red : (isDark ? Colors.white38 : Colors.black38), fontWeight: FontWeight.w900, fontSize: 11)),
          ),
        ),
      ),
    );
  }

  Widget _buildMethodBtn(int index, IconData icon, String label, bool isMobile, Color accentColor) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    bool isSel = _selectedPaymentIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedPaymentIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: EdgeInsets.symmetric(vertical: isMobile ? 12 : 16),
          decoration: BoxDecoration(
            color: isSel ? accentColor.withOpacity(0.1) : (isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02)),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSel ? accentColor : (isDark ? Colors.white.withOpacity(0.05) : Colors.transparent), 
              width: 1.5
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isSel ? accentColor : textColor.withOpacity(0.2), size: 20),
              const SizedBox(height: 6),
              Text(
                label, 
                style: TextStyle(
                  color: isSel ? textColor : textColor.withOpacity(0.3), 
                  fontSize: 8, 
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                )
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryContent() {
    final size = MediaQuery.sizeOf(context);
    final bool isMobile = size.width < 900;
    final paidOrders = context.watch<OrderProvider>().paidOrders;
    final filtered = _historyFilter == 'Todos' ? paidOrders : paidOrders.where((o) => o.paymentMethod == _historyFilter).toList();

    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    return Padding(
      padding: EdgeInsets.all(isMobile ? 12 : 40),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.02) : Colors.white, 
          borderRadius: BorderRadius.circular(24), 
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05))
        ),
        child: Column(
          children: [
            _buildPanelHeader('REGISTRO DE VENTAS', _buildHistoryFilterRow(isMobile), isMobile),
            Expanded(
              child: filtered.isEmpty 
                ? _buildEmptyState(Icons.history_rounded, 'No hay ventas registradas')
                : ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: filtered.length,
                    itemBuilder: (context, i) => _buildHistoryRow(filtered[i]),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryRow(OrderModel o) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.015), 
        borderRadius: BorderRadius.circular(16)
      ),
      child: Row(
        children: [
          Icon(o.isDelivery ? Icons.shopping_bag_outlined : Icons.check_circle_rounded, color: o.isDelivery ? Colors.orange : AppColors.green, size: 24),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text((o.isDelivery ? (o.customerName ?? 'PARA LLEVAR') : 'MESA ${o.tableNumber}').toUpperCase(), style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 13)),
              Text('COBRADO CON ${o.paymentMethod!.toUpperCase()}', style: TextStyle(color: textColor.withOpacity(0.3), fontSize: 9, fontWeight: FontWeight.w900)),
            ],
          ),
          const Spacer(),
          Text('S/ ${o.total.toStringAsFixed(2)}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(width: 16),
          IconButton(onPressed: () => _showTicketDetail(o), icon: Icon(Icons.visibility_rounded, color: textColor.withOpacity(0.2), size: 18)),
        ],
      ),
    );
  }

  Widget _buildHistoryFilterRow(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ['Todos', 'Efectivo', 'Tarjeta', 'Yape'].map((f) => Padding(
          padding: const EdgeInsets.only(left: 8),
          child: ChoiceChip(
            label: Text(f.toUpperCase(), style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            selected: _historyFilter == f,
            onSelected: (val) => setState(() => _historyFilter = f),
            backgroundColor: Colors.transparent,
            selectedColor: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.05),
            labelStyle: TextStyle(color: _historyFilter == f ? textColor : textColor.withOpacity(0.3)),
            side: BorderSide(color: _historyFilter == f ? textColor.withOpacity(0.1) : Colors.transparent),
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildReconciliationContent() {
    final size = MediaQuery.sizeOf(context);
    final bool isMobile = size.width < 900;
    final paidOrders = context.watch<OrderProvider>().paidOrders;
    double cash = 0, card = 0, digital = 0;
    for (var o in paidOrders) {
      if (o.paymentMethod == 'Efectivo') cash += o.total;
      else if (o.paymentMethod == 'Tarjeta') card += o.total;
      else digital += o.total;
    }
    final total = cash + card + digital;

    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 40),
      child: Column(
        children: [
          Row(
            children: [
              _buildStatCard('EFECTIVO', cash, Icons.payments_rounded, Colors.green),
              const SizedBox(width: 16),
              _buildStatCard('TARJETA', card, Icons.credit_card_rounded, Colors.blue),
              const SizedBox(width: 16),
              _buildStatCard('DIGITAL', digital, Icons.qr_code_rounded, Colors.purple),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: EdgeInsets.all(isMobile ? 24 : 48),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.02) : Colors.white,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05)),
            ),
            child: isMobile 
              ? Column(
                  children: [
                     Text('TOTAL RECAUDADO HOY', style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
                    const SizedBox(height: 8),
                    Text('S/ ${total.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.green, fontSize: 32, fontWeight: FontWeight.w900)),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('TOTAL RECAUDADO HOY', style: TextStyle(color: textColor, fontSize: 24, fontWeight: FontWeight.w200, letterSpacing: 4)),
                        Text('BALANCE GENERAL DE VENTAS', style: TextStyle(color: textColor.withOpacity(0.3), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                      ],
                    ),
                    Text('S/ ${total.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.green, fontSize: 56, fontWeight: FontWeight.w900)),
                  ],
                ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  PrintingService.printDailySummary(
                    orders: paidOrders,
                    total: total,
                    cash: cash,
                    card: card,
                    digital: digital,
                  );
                }, 
                icon: const Icon(Icons.print_rounded, size: 20), 
                label: const Text('IMPRIMIR RESUMEN'), 
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 22), 
                  foregroundColor: textColor.withOpacity(0.6), 
                  side: BorderSide(color: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.1))
                )
              ),
              const SizedBox(width: 24),
              ElevatedButton.icon(
                onPressed: () {
                  _showCloseShiftDialog(paidOrders, total, cash, card, digital);
                }, 
                icon: const Icon(Icons.lock_rounded, size: 20), 
                label: const Text('CERRAR TURNO Y CAJA'), 
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.red, 
                  padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 22)
                )
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, double amount, IconData icon, Color color) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.02) : Colors.white, 
          borderRadius: BorderRadius.circular(24), 
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05)), 
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
            const SizedBox(height: 16),
            Text(title, style: TextStyle(color: textColor.withOpacity(0.3), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            const SizedBox(height: 4),
            Text('S/ ${amount.toStringAsFixed(2)}', style: TextStyle(color: textColor, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildPanelHeader(String title, Widget action, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title, 
            style: TextStyle(color: textColor.withOpacity(0.6), fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.5)
          ),
          action,
        ],
      ),
    );
  }

  Widget _buildFilterChips(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final filters = ['TODAS', 'CUENTAS', 'SALÓN', 'PARA LLEVAR'];
    
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: filters.map((f) => Padding(
          padding: const EdgeInsets.only(left: 8),
          child: ChoiceChip(
            label: Text(f.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            selected: _filter == f,
            onSelected: (val) {
              if (val) setState(() => _filter = f);
            },
            backgroundColor: Colors.transparent,
            selectedColor: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.05),
            labelStyle: TextStyle(
              color: _filter == f ? (isDark ? Colors.white : AppColors.red) : textColor.withOpacity(0.3)
            ),
            side: BorderSide(
              color: _filter == f ? (isDark ? Colors.white.withOpacity(0.2) : AppColors.red.withOpacity(0.2)) : Colors.transparent
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            visualDensity: VisualDensity.compact,
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildEmptyState(IconData icon, String message) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: textColor.withOpacity(0.1), size: 48),
          ),
          const SizedBox(height: 16),
          Text(
            message.toUpperCase(), 
            style: TextStyle(color: textColor.withOpacity(0.2), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)
          ),
        ],
      ),
    );
  }

  void _processPayment(
    OrderModel order, 
    String method, {
    required bool printReceipt,
    String? docType,
    String? docNumber,
    String? custName,
  }) {
    final random = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
    final simulatedDocNumber = '${docType == 'Boleta' ? 'B' : 'F'}001-$random';
    final simulatedHash = 'HASH-${random}KIMSA';

    final updatedOrder = order.copyWith(
      customerDocument: docNumber,
      documentType: docType,
      documentNumber: simulatedDocNumber,
      hash: simulatedHash,
      customerName: custName,
      status: 'paid',
      paymentMethod: method,
    );

    context.read<OrderProvider>().confirmPayment(
      order.id, 
      method,
      customerDocument: docNumber,
      documentType: docType,
      documentNumber: simulatedDocNumber,
      hash: simulatedHash,
    );

    context.read<TableProvider>().updateTableStatus(order.tableId, 'available');
    
    if (printReceipt) {
      PrintingService.printReceipt(updatedOrder, paymentMethod: method);
    }
    
    setState(() => _selectedOrderId = null);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(printReceipt ? 'Venta registrada e impresión enviada' : 'Venta registrada correctamente'), 
      backgroundColor: AppColors.green, 
      behavior: SnackBarBehavior.floating
    ));
  }

  void _showCloseShiftDialog(List<OrderModel> orders, double total, double cash, double card, double digital) {
    final isDark = context.read<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    showDialog(
      context: context,
      builder: (context) => _buildGlassDialog(
        title: 'CONFIRMAR CIERRE DE TURNO',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_reset_rounded, color: AppColors.red, size: 64),
            const SizedBox(height: 24),
            Text(
              '¿DESEA FINALIZAR LA JORNADA?',
              style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1),
            ),
            const SizedBox(height: 12),
            Text(
              'Se generará un reporte PDF detallado de las ventas del día (S/ ${total.toStringAsFixed(2)}) para que pueda guardarlo o imprimirlo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 12, height: 1.5),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('CANCELAR', style: TextStyle(color: textColor.withOpacity(0.4), fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await PrintingService.printDailySummary(
                        orders: orders,
                        total: total,
                        cash: cash,
                        card: card,
                        digital: digital,
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('REPORTE GENERADO Y TURNO FINALIZADO', style: TextStyle(fontWeight: FontWeight.bold)),
                            backgroundColor: AppColors.green,
                            behavior: SnackBarBehavior.floating,
                          )
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('CERRAR Y EXPORTAR', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showTicketDetail(OrderModel order) {
    final isMobile = MediaQuery.sizeOf(context).width < 900;
    final isDark = context.read<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    showDialog(
      context: context,
      builder: (context) => _buildGlassDialog(
        title: 'DETALLE DE VENTA FINALIZADA',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var item in order.items) _buildReceiptLine(item, isMobile),
            Divider(color: textColor.withOpacity(0.05), height: 40, thickness: 2),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('METODO PAGO', style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 12, fontWeight: FontWeight.w900)), Text(order.paymentMethod?.toUpperCase() ?? '', style: TextStyle(color: textColor, fontWeight: FontWeight.w900))]),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('TOTAL COBRADO', style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 12, fontWeight: FontWeight.w900)), Text('S/ ${order.total.toStringAsFixed(2)}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 32))]),
            const SizedBox(height: 32),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: textColor, foregroundColor: isDark ? Colors.black : Colors.white, padding: const EdgeInsets.all(20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text('CERRAR DETALLE', style: TextStyle(fontWeight: FontWeight.w900)))),
          ],
        ),
      ),
    );
  }

  Widget _buildGlassDialog({required String title, required Widget content}) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
      child: Center(
        child: Container(
          width: 420,
          margin: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? Colors.black.withOpacity(0.7) : Colors.white.withOpacity(0.95),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.05)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 30, offset: const Offset(0, 15))
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dialog Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05))),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppColors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.auto_fix_high_rounded, color: AppColors.red, size: 18),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        title.toUpperCase(), 
                        style: TextStyle(
                          color: isDark ? Colors.white : AppColors.headerDark, 
                          fontSize: 12, 
                          fontWeight: FontWeight.w900, 
                          letterSpacing: 2
                        )
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(context), 
                        icon: Icon(Icons.close_rounded, color: (isDark ? Colors.white : AppColors.headerDark).withOpacity(0.2), size: 18)
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: content,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
