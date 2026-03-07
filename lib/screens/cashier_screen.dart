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
  String _filter = 'Todas';
  String _historyFilter = 'Todos';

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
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
                _buildSubNavbar(isMobile),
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
            top: -150 + (100 * _bgController.value),
            left: -100 + (200 * (1 - _bgController.value)),
            child: _buildBlurCircle(600, AppColors.red.withOpacity(0.08)),
          ),
          Positioned(
            bottom: -200 + (150 * (1 - _bgController.value)),
            right: -150 + (250 * _bgController.value),
            child: _buildBlurCircle(700, AppColors.green.withOpacity(0.06)),
          ),
          Container(color: Colors.black.withOpacity(0.8)),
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
      height: isMobile ? 80 : 100,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 40),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.2) : Colors.white,
        border: Border(bottom: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey)),
      ),
      child: Row(
        children: [
          _buildBranding(isMobile),
          const Spacer(),
          _buildUserActionMenu(),
        ],
      ),
    );
  }

  Widget _buildBranding(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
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
                      color: isDark ? Colors.white : AppColors.red,
                      fontSize: isMobile ? 18 : 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: isMobile ? 2 : 6)),
              if (!isMobile) const SizedBox(width: 12),
              if (!isMobile)
                const Text('FINTECH COMMAND',
                    style: TextStyle(
                        color: AppColors.green,
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                        letterSpacing: 2)),
              const Spacer(),
              StreamBuilder<DateTime>(
                stream: _timeStream,
                builder: (context, snapshot) {
                  final now = snapshot.data ?? DateTime.now();
                  return Text(
                    DateFormat('HH:mm').format(now),
                    style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.w900,
                        fontSize: isMobile ? 14 : 20),
                  );
                },
              ),
            ],
          ),
          Text(DateFormat('EEEE, d MMMM').format(DateTime.now()).toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: isDark ? Colors.white38 : AppColors.grey,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1)),
        ],
      ),
    );
  }

  Widget _buildSubNavbar(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 40, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        border: Border(bottom: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05))),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildNavButton(0, 'COBROS', Icons.account_balance_wallet_rounded, isMobile),
            const SizedBox(width: 12),
            _buildNavButton(1, 'HISTORIAL', Icons.history_rounded, isMobile),
            const SizedBox(width: 12),
            _buildNavButton(2, 'ARQUEO', Icons.analytics_rounded, isMobile),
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
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.green.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected ? [
            BoxShadow(
              color: AppColors.green.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ] : [],
        ),
        child: Row(
          children: [
            Icon(
              icon, 
              color: isSelected ? AppColors.red : textColor.withOpacity(0.3), 
              size: 20
            ),
            const SizedBox(width: 12),
            Text(
              label, 
              style: TextStyle(
                color: isSelected ? (isDark ? Colors.white : AppColors.headerDark) : textColor.withOpacity(0.3), 
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700, 
                fontSize: 12, 
                letterSpacing: 1.5,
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
    return PopupMenuButton<int>(
      offset: const Offset(0, 50),
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.black.withOpacity(0.05)),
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
                          Text(name, style: const TextStyle(color: AppColors.headerDark, fontWeight: FontWeight.bold)),
                          Text(auth.currentUserData?.email ?? '', style: const TextStyle(color: Colors.black45, fontSize: 11)),
                        ],
                      ),
                    ),
                    Switch(
                      value: themeProv.isDarkMode('cashier'),
                      onChanged: (val) => themeProv.toggleTheme('cashier', val),
                      activeColor: AppColors.green,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(themeProv.isDarkMode('cashier') ? 'MODO OSCURO ACTIVO' : 'MODO CLARO ACTIVO', 
                  style: TextStyle(color: themeProv.isDarkMode('cashier') ? AppColors.green : Colors.black26, fontSize: 9, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<int>(
          value: 1,
          onTap: () => auth.logout().then((_) => Navigator.pushReplacementNamed(context, '/login')),
          child: const Row(
            children: [
              Icon(Icons.logout, color: AppColors.red, size: 18),
              SizedBox(width: 12),
              Text('CERRAR SESIÓN', style: TextStyle(color: AppColors.headerDark, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: Colors.black.withOpacity(0.04), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.black.withOpacity(0.08))),
        child: Row(
          children: [
            CircleAvatar(radius: 14, backgroundColor: AppColors.green.withOpacity(0.2), child: Text(name[0].toUpperCase(), style: const TextStyle(color: AppColors.green, fontSize: 10, fontWeight: FontWeight.bold))),
            const SizedBox(width: 8),
            const Icon(Icons.keyboard_arrow_down, color: Colors.black45, size: 18),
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
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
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
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 40, vertical: 20),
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

    if (_filter == 'Esperando pago') filtered = filtered.where((o) => o.status == 'waiting_payment').toList();
    if (_filter == 'En Consumo') filtered = filtered.where((o) => o.status == 'delivered').toList();
    if (_filter == 'Cocina / Otros') filtered = filtered.where((o) => o.status != 'waiting_payment' && o.status != 'delivered').toList();

    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.white, 
        borderRadius: BorderRadius.circular(24), 
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08)), 
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.02), blurRadius: 20, offset: const Offset(0, 10))]
      ),
      child: Column(
        children: [
          _buildPanelHeader('CUENTAS ACTIVAS', _buildFilterDropdown(), isMobile),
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
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected 
              ? (isDark ? AppColors.red.withOpacity(0.1) : Colors.white) 
              : (isDark ? Colors.white.withOpacity(0.02) : Colors.white),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected 
                ? AppColors.red 
                : (isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: AppColors.red.withOpacity(0.15),
              blurRadius: 20,
              offset: const Offset(0, 8),
            )
          ] : [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: order.status == 'waiting_payment' 
                    ? AppColors.green.withOpacity(0.1)
                    : (isDark ? Colors.white.withOpacity(0.05) : AppColors.background),
                borderRadius: BorderRadius.circular(16)
              ),
              child: Icon(
                order.isDelivery ? Icons.shopping_bag_outlined : Icons.table_restaurant_rounded, 
                color: order.status == 'waiting_payment' ? AppColors.green : (isDark ? Colors.white24 : Colors.black26), 
                size: 24
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName.toUpperCase(), 
                    style: TextStyle(
                      color: textColor, 
                      fontWeight: FontWeight.w900, 
                      fontSize: 15,
                      letterSpacing: 0.5,
                    )
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.person_outline, size: 10, color: textColor.withOpacity(0.3)),
                      const SizedBox(width: 4),
                      Text(
                        order.waiterName.toUpperCase(), 
                        style: TextStyle(
                          color: textColor.withOpacity(0.35), 
                          fontSize: 9, 
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        )
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'S/ ${order.total.toStringAsFixed(2)}', 
                  style: TextStyle(
                    color: isSelected ? AppColors.red : textColor, 
                    fontWeight: FontWeight.w900, 
                    fontSize: 18,
                    letterSpacing: -0.5,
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
    Color color = Colors.black45;
    String text = 'EN ESPERA'; 
    if (status == 'waiting_payment') { color = AppColors.green; text = 'LISTA PAGO'; }
    else if (status == 'delivered') { color = Colors.blue; text = 'CONSUMIENDO'; }
    else if (status == 'ready') { color = Colors.orange; text = 'LISTO'; }
    else if (status == 'preparing') { color = Colors.orange; text = 'EN COCINA'; }
    else if (status == 'pending') { color = Colors.blue; text = 'NUEVO'; }

    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1), 
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
    );
  }

  Widget _buildPaymentDetailPanel(bool isMobile, {required bool isStandalone}) {
    final activeOrders = context.watch<OrderProvider>().activeOrders;
    if (_selectedOrderId == null || !activeOrders.any((o) => o.id == _selectedOrderId)) {
      return Container(
        height: isStandalone ? 200 : null,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.black.withOpacity(0.08))),
        child: _buildEmptyState(Icons.ads_click_rounded, 'Selecciona una mesa'),
      );
    }

    final order = activeOrders.firstWhere((o) => o.id == _selectedOrderId);
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    Widget content = Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.white, 
        borderRadius: BorderRadius.circular(24), 
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08)), 
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.02), blurRadius: 20, offset: const Offset(0, 10))]
      ),
      child: Column(
        children: [
          _buildPanelHeader(isMobile ? 'CUENTA' : 'RESUMEN DE PAGO', IconButton(onPressed: _showCancelDialog, icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.red, size: 24)), isMobile),
          if (isStandalone)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: order.items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildReceiptLine(item, isMobile),
                )).toList(),
              ),
            )
          else
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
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

    return isStandalone ? content : content;
  }

  Widget _buildReceiptLine(OrderItem item, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Row(
      children: [
        Text('${item.quantity}x', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w900, fontSize: isMobile ? 13 : 18)),
        const SizedBox(width: 12),
        Expanded(child: Text(item.productName.toUpperCase(), style: TextStyle(color: textColor, fontSize: isMobile ? 11 : 16, fontWeight: FontWeight.w900))),
        Text('S/ ${item.totalItemPrice.toStringAsFixed(2)}', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: isMobile ? 11 : 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildPaymentActionSection(OrderModel order, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final bool canPay = order.status == 'waiting_payment';

    return Container(
      padding: EdgeInsets.all(isMobile ? 20 : 32),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.01) : Colors.white, 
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
                'MESA ${order.tableNumber}', 
                style: TextStyle(
                  color: isDark ? Colors.white24 : AppColors.grey, 
                  fontWeight: FontWeight.w900, 
                  fontSize: 12, 
                  letterSpacing: 2
                )
              ),
              const Spacer(),
              Text(
                'S/ ${order.total.toStringAsFixed(2)}', 
                style: TextStyle(
                  color: canPay ? AppColors.green : textColor, 
                  fontWeight: FontWeight.w900, 
                  fontSize: isMobile ? 32 : 48,
                  letterSpacing: -2,
                )
              ),
            ],
          ),
          SizedBox(height: isMobile ? 20 : 30),
          Row(
            children: [
              _buildMethodBtn(0, Icons.payments_rounded, 'EFECTIVO', isMobile, AppColors.green),
              const SizedBox(width: 12),
              _buildMethodBtn(1, Icons.credit_card_rounded, 'TARJETA', isMobile, Colors.blue),
              const SizedBox(width: 12),
              _buildMethodBtn(2, Icons.qr_code_rounded, 'YAPE', isMobile, Colors.purple),
            ],
          ),
          SizedBox(height: isMobile ? 20 : 30),
          SizedBox(
            width: double.infinity, height: isMobile ? 64 : 80,
            child: ElevatedButton(
              onPressed: canPay ? () => _showPaymentOptions(order) : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: canPay ? AppColors.green : (isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey), 
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: canPay ? 8 : 0,
                shadowColor: AppColors.green.withOpacity(0.4),
              ),
              child: Text(
                canPay 
                  ? 'CONFIRMAR Y COBRAR' 
                  : (order.status == 'pending' ? 'NUEVO PEDIDO' : 
                     order.status == 'ready' ? 'PEDIDO LISTO' :
                     order.status == 'delivered' ? 'CONSUMIENDO...' : 'EN COCINA'), 
                style: TextStyle(
                  fontWeight: FontWeight.w900, 
                  letterSpacing: 2, 
                  fontSize: isMobile ? 16 : 20
                )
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

    showDialog(
      context: context,
      builder: (context) => _buildGlassDialog(
        title: 'OPCIONES DE COBRO',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('MESA ${order.tableNumber}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 24)),
            const SizedBox(height: 8),
            Text('TOTAL: S/ ${order.total.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w900, fontSize: 32)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: textColor.withOpacity(0.05), borderRadius: BorderRadius.circular(8)),
              child: Text('METODO: $method', style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () { 
                  _processPayment(order, method, printReceipt: true); 
                  Navigator.pop(context); 
                }, 
                icon: const Icon(Icons.print_rounded, size: 18),
                label: const Text('COBRAR E IMPRIMIR BOLETA'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.all(22), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 2),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () { 
                  _processPayment(order, method, printReceipt: false); 
                  Navigator.pop(context); 
                }, 
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: const Text('COBRAR SIN IMPRIMIR'),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.green, width: 2), padding: const EdgeInsets.all(22), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), foregroundColor: AppColors.green),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: Text('VOLVER AL PANEL', style: TextStyle(color: textColor.withOpacity(0.35), fontWeight: FontWeight.bold))
            ),
          ],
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
          padding: EdgeInsets.symmetric(vertical: isMobile ? 12 : 20),
          decoration: BoxDecoration(
            color: isSel ? accentColor.withOpacity(0.12) : (isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02)),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSel ? accentColor : (isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08)), 
              width: isSel ? 2 : 1.5
            ),
            boxShadow: isSel ? [
              BoxShadow(color: accentColor.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 5))
            ] : [],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isSel ? accentColor : textColor.withOpacity(0.3), size: isMobile ? 22 : 32),
              const SizedBox(height: 8),
              Text(
                label, 
                style: TextStyle(
                  color: isSel ? (isDark ? Colors.white : AppColors.headerDark) : textColor.withOpacity(0.3), 
                  fontSize: isMobile ? 9 : 11, 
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
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08))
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
    final displayName = o.isDelivery
        ? (o.customerName ?? 'Para Llevar')
        : 'Mesa ${o.tableNumber}';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.015), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          o.isDelivery
              ? const Icon(Icons.shopping_bag_outlined, color: Colors.orange, size: 24)
              : const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 24),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(displayName.toUpperCase(), style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 13)),
              Text('METODO: ${o.paymentMethod!.toUpperCase()}', style: TextStyle(color: textColor.withOpacity(0.35), fontSize: 9, fontWeight: FontWeight.w900)),
            ],
          ),
          const Spacer(),
          Text('S/ ${o.total.toStringAsFixed(2)}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(width: 20),
          IconButton(onPressed: () => _showTicketDetail(o), icon: Icon(Icons.visibility_rounded, color: textColor.withOpacity(0.2), size: 20)),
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
          padding: EdgeInsets.only(left: isMobile ? 4 : 8),
          child: ChoiceChip(
            label: Text(f.toUpperCase(), style: TextStyle(fontSize: isMobile ? 8 : 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            selected: _historyFilter == f,
            onSelected: (val) => setState(() => _historyFilter = f),
            backgroundColor: Colors.transparent,
            selectedColor: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.08),
            labelStyle: TextStyle(color: _historyFilter == f ? textColor : textColor.withOpacity(0.38)),
            side: BorderSide(color: _historyFilter == f ? textColor.withOpacity(0.2) : Colors.transparent),
            visualDensity: isMobile ? VisualDensity.compact : VisualDensity.standard,
            materialTapTargetSize: isMobile ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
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
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 40),
      child: Column(
        children: [
          if (isMobile)
            Column(
              children: [
                _buildStatCard('EFECTIVO', cash, Icons.payments_rounded, Colors.green),
                const SizedBox(height: 12),
                _buildStatCard('TARJETA', card, Icons.credit_card_rounded, Colors.blue),
                const SizedBox(height: 12),
                _buildStatCard('DIGITAL', digital, Icons.qr_code_rounded, Colors.purple),
              ],
            )
          else
            Row(
              children: [
                _buildStatCard('EFECTIVO', cash, Icons.payments_rounded, Colors.green),
                const SizedBox(width: 24),
                _buildStatCard('TARJETA', card, Icons.credit_card_rounded, Colors.blue),
                const SizedBox(width: 24),
                _buildStatCard('DIGITAL', digital, Icons.qr_code_rounded, Colors.purple),
              ],
            ),
          const SizedBox(height: 24),
          Container(
            padding: EdgeInsets.all(isMobile ? 24 : 48),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withOpacity(0.02) : Colors.white,
              borderRadius: BorderRadius.circular(isMobile ? 24 : 32),
              border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.1)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.04), blurRadius: 30, offset: const Offset(0, 15))],
            ),
            child: isMobile 
              ? Column(
                  children: [
                     Text('TOTAL RECAUDADO', style: TextStyle(color: isDark ? Colors.white30 : Colors.black.withOpacity(0.4), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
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
                      Text('TOTAL RECAUDADO HOY', style: TextStyle(color: isDark ? Colors.white : AppColors.headerDark, fontSize: 24, fontWeight: FontWeight.w200, letterSpacing: 4)),
                      Text('CIERRE PARCIAL SUGERIDO', style: TextStyle(color: isDark ? Colors.white30 : Colors.black.withOpacity(0.4), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
                    ],
                  ),
                    Text('S/ ${total.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.green, fontSize: 56, fontWeight: FontWeight.w900)),
                  ],
                ),
          ),
          const SizedBox(height: 24),
          isMobile 
            ? Column(
                children: [
                  SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: () {}, icon: const Icon(Icons.print_rounded, size: 20), label: const Text('IMPRIMIR RESUMEN'), style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(20), backgroundColor: Colors.black45))),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: () {}, icon: const Icon(Icons.lock_rounded, size: 20), label: const Text('CERRAR TURNO'), style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, padding: const EdgeInsets.all(20)))),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.print_rounded, size: 20), label: const Text('IMPRIMIR RESUMEN DIARIO'), style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 22), foregroundColor: isDark ? Colors.white70 : Colors.black45, side: BorderSide(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.1)))),
                  const SizedBox(width: 24),
                  ElevatedButton.icon(onPressed: () {}, icon: const Icon(Icons.lock_rounded, size: 20), label: const Text('CERRAR TURNO Y CAJA'), style: ElevatedButton.styleFrom(backgroundColor: AppColors.red.withOpacity(0.9), padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 22), elevation: 4, shadowColor: AppColors.red.withOpacity(0.3))),
                ],
              ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, double amount, IconData icon, Color color) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : Colors.white, 
        borderRadius: BorderRadius.circular(24), 
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08)), 
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.02), blurRadius: 10, offset: const Offset(0, 5))]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color, size: 28)),
          const SizedBox(height: 24),
          Text(title, style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2)),
          Text('S/ ${amount.toStringAsFixed(2)}', style: TextStyle(color: textColor, fontSize: 28, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _buildPanelHeader(String title, Widget action, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 24),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title, 
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: isMobile ? 9 : 12, letterSpacing: isMobile ? 0.5 : 1)
            ),
          ),
          const SizedBox(width: 8),
          if (isMobile) Flexible(child: action) else action,
        ],
      ),
    );
  }

  Widget _buildFilterDropdown() {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return PopupMenuButton<String>(
      onSelected: (v) => setState(() => _filter = v),
      color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08))),
      itemBuilder: (context) => ['Todas', 'Esperando pago', 'En Consumo', 'Cocina / Otros'].map((s) => PopupMenuItem(value: s, child: Text(s.toUpperCase(), style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.w900)))).toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), 
        decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.02), borderRadius: BorderRadius.circular(10), border: Border.all(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08))), 
        child: Row(children: [Text(_filter.toUpperCase(), style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 10, fontWeight: FontWeight.w900)), const SizedBox(width: 8), Icon(Icons.filter_list, color: textColor.withOpacity(0.4), size: 16)])
      ),
    );
  }

  Widget _buildEmptyState(IconData icon, String text) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : Colors.black;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: textColor.withOpacity(0.04), size: 120),
          const SizedBox(height: 16),
          Text(text.toUpperCase(), style: TextStyle(color: textColor.withOpacity(0.15), fontWeight: FontWeight.w900, letterSpacing: 2.5, fontSize: 11)),
        ],
      ),
    );
  }

  void _processPayment(OrderModel order, String method, {required bool printReceipt}) {
    context.read<OrderProvider>().confirmPayment(order.id, method);
    context.read<TableProvider>().updateTableStatus(order.tableId, 'available');
    if (printReceipt) {
      PrintingService.printReceipt(order, paymentMethod: method);
    }
    setState(() => _selectedOrderId = null);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(printReceipt ? 'Cobro exitoso e impresión enviada' : 'Cobro exitoso sin impresión'), backgroundColor: AppColors.green, behavior: SnackBarBehavior.floating));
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

  void _showCancelDialog() {
    if (_selectedOrderId == null) return;
    final isDark = context.read<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final pinController = TextEditingController();
    final rootMessenger = ScaffoldMessenger.of(context);
    // ← errorMsg fuera del builder para que NO se reinicie en cada setDialogState
    String? errorMsg;
    
    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return _buildGlassDialog(
            title: 'ANULAR PEDIDO ACTIVO',
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Esta acción requiere autorización del supervisor.', style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 12, fontWeight: FontWeight.w900)),
                const SizedBox(height: 24),
                TextField(
                  controller: pinController,
                  obscureText: true, 
                  keyboardType: TextInputType.number, 
                  textAlign: TextAlign.center, 
                  style: TextStyle(color: textColor, fontSize: 32, letterSpacing: 10, fontWeight: FontWeight.w900), 
                  decoration: InputDecoration(
                    hintText: 'PIN', 
                    hintStyle: TextStyle(color: textColor.withOpacity(0.08)), 
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)), 
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: textColor.withOpacity(0.1)))
                  ),
                  onChanged: (_) {
                    if (errorMsg != null) setDialogState(() => errorMsg = null);
                  },
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: AppColors.red.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline_rounded, color: AppColors.red, size: 16),
                        const SizedBox(width: 8),
                        Text(errorMsg!, style: const TextStyle(color: AppColors.red, fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(child: TextButton(onPressed: () => Navigator.pop(dialogCtx), child: Text('VOLVER', style: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.w900)))),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () { 
                          final pinText = pinController.text.trim();
                          final config = context.read<ConfigProvider>().config;
                          final correctPin = config['cancelPin'] ?? '1234';
                          
                          if (pinText.isEmpty) {
                            setDialogState(() => errorMsg = 'Ingresa el PIN');
                            return;
                          }

                          if (pinText == correctPin) {
                            context.read<OrderProvider>().cancelOrder(_selectedOrderId!); 
                            Navigator.pop(dialogCtx); 
                            setState(() => _selectedOrderId = null);
                            rootMessenger.showSnackBar(SnackBar(
                              content: const Text('Pedido anulado correctamente'),
                              backgroundColor: AppColors.green,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              margin: const EdgeInsets.all(16),
                            ));
                          } else {
                            setDialogState(() => errorMsg = 'El PIN es incorrecto');
                          }
                        }, 
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: Colors.white, padding: const EdgeInsets.all(20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), 
                        child: const Text('ANULAR AHORA', style: TextStyle(fontWeight: FontWeight.w900))
                      )
                    ),
                  ],
                ),
              ],
            ),
          );
        }
      ),
    );
  }

  Widget _buildGlassDialog({required String title, required Widget content}) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E1E).withOpacity(0.9) : Colors.white,
        elevation: 20,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: isDark ? Colors.white.withOpacity(0.1) : Colors.black.withOpacity(0.1))),
        title: Text(title, style: TextStyle(color: isDark ? Colors.white : AppColors.headerDark, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 2), textAlign: TextAlign.center),
        content: content,
      ),
    );
  }
}
