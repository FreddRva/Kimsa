import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/data/models/order_model.dart';

extension _ColorOpacityCompat on Color {
  Color withOpacityCompat(double opacity) {
    final a = (opacity * 255).round().clamp(0, 255).toInt();
    return withAlpha(a);
  }
}

class ActiveOrdersList extends StatelessWidget {
  final bool isMobile;
  final String filter;
  final String? selectedOrderId;
  final Function(String) onOrderSelected;
  final Function(String) onFilterChanged;

  const ActiveOrdersList({
    super.key,
    required this.isMobile,
    required this.filter,
    required this.selectedOrderId,
    required this.onOrderSelected,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final activeOrders = context.watch<OrderProvider>().activeOrders;
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    List<OrderModel> filtered = List.from(activeOrders);
    filtered.sort((a, b) => (a.createdAt ?? DateTime.now()).compareTo(b.createdAt ?? DateTime.now()));

    if (filter == 'SALÓN') filtered = filtered.where((o) => !o.isDelivery).toList();
    if (filter == 'PARA LLEVAR') filtered = filtered.where((o) => o.isDelivery).toList();

    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacityCompat(0.02) : Colors.white, 
        borderRadius: BorderRadius.circular(24), 
        border: Border.all(color: isDark ? Colors.white.withOpacityCompat(0.08) : Colors.black.withOpacityCompat(0.05)), 
      ),
      child: Column(
        children: [
          _buildPanelHeader('CUENTAS ACTIVAS', _buildFilterChips(isDark, textColor), isDark, textColor),
          Expanded(
            child: filtered.isEmpty 
              ? _buildEmptyState(isDark, textColor, Icons.receipt_rounded, 'No hay mesas activas')
              : ListView.builder(
                  padding: EdgeInsets.all(isMobile ? 12 : 20),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) => _buildOrderRow(filtered[i], isDark, textColor),
                  physics: const BouncingScrollPhysics(),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelHeader(String title, Widget action, bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: isDark ? Colors.white.withOpacityCompat(0.05) : Colors.black.withOpacityCompat(0.05))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(color: textColor.withOpacityCompat(0.6), fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1.5)),
          const SizedBox(width: 16),
          Flexible(child: action),
        ],
      ),
    );
  }

  Widget _buildFilterChips(bool isDark, Color textColor) {
    final filters = ['TODAS', 'SALÓN', 'PARA LLEVAR'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((f) => Padding(
          padding: const EdgeInsets.only(left: 8),
          child: ChoiceChip(
            label: Text(f.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            selected: filter == f,
            onSelected: (val) { if (val) onFilterChanged(f); },
            backgroundColor: Colors.transparent,
            selectedColor: isDark ? Colors.white.withOpacityCompat(0.1) : Colors.black.withOpacityCompat(0.05),
            labelStyle: TextStyle(color: filter == f ? (isDark ? Colors.white : AppColors.red) : textColor.withOpacityCompat(0.3)),
            side: BorderSide(color: filter == f ? (isDark ? Colors.white.withOpacityCompat(0.2) : AppColors.red.withOpacityCompat(0.2)) : Colors.transparent),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            visualDensity: VisualDensity.compact,
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildOrderRow(OrderModel order, bool isDark, Color textColor) {
    final isSelected = order.id == selectedOrderId;
    final displayName = order.isDelivery ? (order.customerName ?? 'Para Llevar') : 'Mesa ${order.tableNumber}';
    
    return GestureDetector(
      onTap: () => onOrderSelected(order.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? (isDark ? Colors.white.withOpacityCompat(0.08) : Colors.white) 
              : (isDark ? Colors.white.withOpacityCompat(0.03) : Colors.white.withOpacityCompat(0.5)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? AppColors.red.withOpacityCompat(0.8) : (isDark ? Colors.white.withOpacityCompat(0.05) : Colors.black.withOpacityCompat(0.05)), width: isSelected ? 2 : 1),
          boxShadow: isSelected ? [BoxShadow(color: AppColors.red.withOpacityCompat(0.2), blurRadius: 15, offset: const Offset(0, 8))] : [],
        ),
        child: Row(
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: isSelected ? AppColors.red.withOpacityCompat(0.1) : (isDark ? Colors.white.withOpacityCompat(0.05) : Colors.black.withOpacityCompat(0.03)), borderRadius: BorderRadius.circular(14)),
              child: Icon(order.isDelivery ? Icons.shopping_bag_rounded : Icons.table_restaurant_rounded, color: isSelected ? AppColors.red : textColor.withOpacityCompat(0.4), size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(displayName.toUpperCase(), style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 0.5)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Text('ATENDIDO POR:', style: TextStyle(color: textColor.withOpacityCompat(0.2), fontSize: 8, fontWeight: FontWeight.w900)),
                    const SizedBox(width: 6),
                    Text(order.waiterName.toUpperCase(), style: TextStyle(color: textColor.withOpacityCompat(0.5), fontSize: 9, fontWeight: FontWeight.w800)),
                  ]),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('S/ ${order.total.toStringAsFixed(2)}', style: TextStyle(color: isSelected ? AppColors.red : textColor, fontWeight: FontWeight.w900, fontSize: 16)),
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
    if (status == 'waiting_payment') { color = AppColors.green; text = 'CUENTA'; }
    else if (status == 'delivered') { color = Colors.blue; text = 'EN MESA'; }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: color.withOpacityCompat(0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: TextStyle(color: color, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
    );
  }

  Widget _buildEmptyState(bool isDark, Color textColor, IconData icon, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: isDark ? Colors.white.withOpacityCompat(0.02) : Colors.black.withOpacityCompat(0.02), shape: BoxShape.circle), child: Icon(icon, color: textColor.withOpacityCompat(0.1), size: 48)),
          const SizedBox(height: 16),
          Text(message.toUpperCase(), style: TextStyle(color: textColor.withOpacityCompat(0.2), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        ],
      ),
    );
  }
}
