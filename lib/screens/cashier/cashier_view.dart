import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/providers/auth_provider.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/providers/table_provider.dart';
import 'package:kimsa/data/models/order_model.dart';
import 'package:kimsa/services/printing_service.dart';
import 'package:kimsa/providers/config_provider.dart';
import '../../widgets/sync_indicator.dart';

// Componentes modulares
import 'components/active_orders_list.dart';
import 'components/sales_history_list.dart';
import 'components/cashier_stats_view.dart';
import 'components/payment_detail_panel.dart';
import 'components/cashier_dialogs.dart';

class CashierView extends StatefulWidget {
  const CashierView({super.key});

  @override
  State<CashierView> createState() => _CashierViewState();
}

class _CashierViewState extends State<CashierView> with TickerProviderStateMixin {
  int _selectedTabIndex = 0;
  int _selectedPaymentIndex = 0;
  String? _selectedOrderId;
  String _filter = 'TODAS';
  String _historyFilter = 'Todos';

  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(vsync: this, duration: const Duration(seconds: 15))..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _selectFirstOrder());
  }

  void _selectFirstOrder() {
    final activeOrders = context.read<OrderProvider>().activeOrders;
    if (activeOrders.isNotEmpty && _selectedOrderId == null) {
      try {
        setState(() => _selectedOrderId = activeOrders.firstWhere((o) => o.status == 'waiting_payment').id);
      } catch (_) {
        setState(() => _selectedOrderId = activeOrders.first.id);
      }
    }
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  void _processPayment(OrderModel order, String method, {required bool printReceipt, String? docType, String? docNumber, String? custName}) {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString().substring(7);
    final ticketNumber = 'TK-$timestamp';

    final updatedOrder = order.copyWith(
      customerDocument: docNumber, 
      documentType: 'Ticket',
      documentNumber: ticketNumber, 
      customerName: custName, 
      status: 'paid', 
      paymentMethod: method,
    );

    context.read<OrderProvider>().confirmPayment(
      order.id, 
      method, 
      customerDocument: docNumber, 
      documentType: 'Ticket', 
      documentNumber: ticketNumber,
    );
    context.read<TableProvider>().updateTableStatus(order.tableId, 'available');
    
    if (printReceipt) {
      PrintingService.printReceipt(updatedOrder, paymentMethod: method, config: context.read<ConfigProvider>().config);
    }
    
    setState(() => _selectedOrderId = null);
    _selectFirstOrder();
  }

  void _showOrderDetailsSheet(OrderModel order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xFF111827), // Sólido
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => PaymentDetailPanel(
        order: order,
        selectedPaymentIndex: _selectedPaymentIndex,
        isMobile: true,
        isStandalone: true,
        onPaymentMethodSelected: (idx) => setState(() => _selectedPaymentIndex = idx),
        onShowPaymentOptions: (order, isInvoicing) {
          Navigator.pop(context);
          CashierDialogs.showPaymentOptions(context, order, _selectedPaymentIndex, isInvoicing, _processPayment);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bool isMobile = size.width < 900;
    const Color panelBg = Color(0xFF020202);

    return Scaffold(
      backgroundColor: panelBg,
      body: Stack(
        children: [
          _buildThemedBackground(),
          SafeArea(child: Column(children: [
            _buildTopHeader(isMobile),
            if (isMobile) _buildSubNavbar(true),
            Expanded(child: _buildMainContent(isMobile)),
          ])),
        ],
      ),
      floatingActionButton: (isMobile && _selectedOrderId != null) ? FloatingActionButton(
        backgroundColor: AppColors.red,
        onPressed: () {
          final activeOrders = context.read<OrderProvider>().activeOrders;
          final order = activeOrders.firstWhere((o) => o.id == _selectedOrderId);
          _showOrderDetailsSheet(order);
        },
        child: const Icon(Icons.payments_rounded, color: Colors.white),
      ) : null,
    );
  }

  Widget _buildTopHeader(bool isMobile) {
    return Container(
      height: isMobile ? 70 : 90,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 32),
      decoration: BoxDecoration(color: Colors.black.withOpacity(0.4)),
      child: Row(children: [
        _buildBranding(isMobile),
        if (!isMobile) ...[const SizedBox(width: 40), _buildSubNavbar(false)],
        const Spacer(),
        _buildUserActionMenu(),
      ]),
    );
  }

  Widget _buildBranding(bool isMobile) {
    return Row(children: [
      Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.red, Color(0xFF920000)]), borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: AppColors.red.withOpacity(0.3), blurRadius: 10)]), child: const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 20)),
      const SizedBox(width: 12),
      Text('KIMSA', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 2)),
      const SizedBox(width: 16),
      const SyncIndicator(isDark: true),
    ]);
  }

  Widget _buildSubNavbar(bool isMobile) {
    return SingleChildScrollView(scrollDirection: Axis.horizontal, child: Padding(
      padding: EdgeInsets.symmetric(vertical: isMobile ? 8 : 0),
      child: Row(children: [
        _buildNavButton(0, 'VENTAS', Icons.auto_awesome_mosaic_rounded),
        const SizedBox(width: 8),
        _buildNavButton(1, 'HISTORIAL', Icons.history_rounded),
        const SizedBox(width: 8),
        _buildNavButton(2, 'CAJA CHICA', Icons.analytics_rounded),
      ]),
    ));
  }

  Widget _buildNavButton(int index, String label, IconData icon) {
    bool isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTabIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: isSelected ? Colors.white10 : Colors.transparent, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [Icon(icon, color: isSelected ? AppColors.red : Colors.white24, size: 18), const SizedBox(width: 10), Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.white24, fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600, fontSize: 11, letterSpacing: 1))]),
      ),
    );
  }

  Widget _buildMainContent(bool isMobile) {
    final activeOrders = context.watch<OrderProvider>().activeOrders;
    final selectedOrder = _selectedOrderId != null && activeOrders.any((o) => o.id == _selectedOrderId) ? activeOrders.firstWhere((o) => o.id == _selectedOrderId) : null;

    switch (_selectedTabIndex) {
        case 0: return Padding(
            padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 40, vertical: 20),
            child: Row(children: [
              Expanded(flex: 5, child: ActiveOrdersList(
                isMobile: isMobile, 
                filter: _filter, 
                selectedOrderId: _selectedOrderId, 
                onOrderSelected: (id) => setState(() => _selectedOrderId = id), 
                onFilterChanged: (f) => setState(() => _filter = f))),
              if (!isMobile) ...[const SizedBox(width: 32), Expanded(flex: 3, child: PaymentDetailPanel(order: selectedOrder, selectedPaymentIndex: _selectedPaymentIndex, isMobile: false, isStandalone: false, onPaymentMethodSelected: (idx) => setState(() => _selectedPaymentIndex = idx), onShowPaymentOptions: (order, isInvoicing) => CashierDialogs.showPaymentOptions(context, order, _selectedPaymentIndex, isInvoicing, _processPayment)))]
            ]),
          );
      case 1: return SalesHistoryList(isMobile: isMobile, historyFilter: _historyFilter, onFilterChanged: (f) => setState(() => _historyFilter = f), onShowDetail: (o) => CashierDialogs.showTicketDetail(context, o));
      case 2: return CashierStatsView(isMobile: isMobile, onShowCloseShift: (orders, total, cash, card, digital) => CashierDialogs.showCloseShiftDialog(context, orders, total, cash, card, digital));
      default: return const SizedBox();
    }
  }

  Widget _buildUserActionMenu() {
    final auth = context.read<AuthProvider>();
    final name = auth.currentUserData?.name ?? 'CAJERO';
    return PopupMenuButton<int>(
      offset: const Offset(0, 50), color: const Color(0xFF1E1E1E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (context) => [
        PopupMenuItem(enabled: false, child: ListTile(dense: true, title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)), subtitle: Text(auth.currentUserData?.email ?? '', style: const TextStyle(color: Colors.white24, fontSize: 10)))),
        const PopupMenuDivider(),
        PopupMenuItem(onTap: () => auth.logout().then((_) => Navigator.pushReplacementNamed(context, '/login')), child: const ListTile(dense: true, leading: Icon(Icons.logout, color: AppColors.red), title: Text('CERRAR SESIÓN', style: TextStyle(color: Colors.white)))),
      ],
      child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12)), child: Row(children: [CircleAvatar(radius: 14, backgroundColor: AppColors.green, child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 12))), const SizedBox(width: 8), const Icon(Icons.keyboard_arrow_down, color: Colors.white24, size: 18)])),
    );
  }

  Widget _buildThemedBackground() => Positioned.fill(child: Image.asset('assets/images/FondoMozo.png', fit: BoxFit.cover, color: Colors.black.withOpacity(0.85), colorBlendMode: BlendMode.darken));
}
