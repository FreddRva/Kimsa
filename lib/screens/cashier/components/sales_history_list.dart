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

class SalesHistoryList extends StatelessWidget {
  final bool isMobile;
  final String historyFilter;
  final Function(String) onFilterChanged;
  final Function(OrderModel) onShowDetail;

  const SalesHistoryList({
    super.key,
    required this.isMobile,
    required this.historyFilter,
    required this.onFilterChanged,
    required this.onShowDetail,
  });

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final paidOrders = orderProvider.paidOrders;
    final cancelledOrders = orderProvider.cancelledOrders;
    
    List<OrderModel> filtered;
    if (historyFilter == 'ANULADOS') {
      filtered = cancelledOrders;
    } else {
      filtered = historyFilter == 'Todos' ? paidOrders : paidOrders.where((o) => o.paymentMethod == historyFilter).toList();
    }
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacityCompat(0.02) : Colors.white, 
        borderRadius: BorderRadius.circular(24), 
        border: Border.all(color: isDark ? Colors.white.withOpacityCompat(0.08) : Colors.black.withOpacityCompat(0.05))
      ),
      child: Column(
        children: [
          _buildHeader('REGISTRO DE VENTAS', _buildFilterRow(isDark, textColor), isDark, textColor),
          Expanded(
            child: filtered.isEmpty 
              ? _buildEmptyState(isDark, textColor)
              : ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) => _buildHistoryRow(filtered[i], isDark, textColor),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(String title, Widget action, bool isDark, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: isDark ? Colors.white.withOpacityCompat(0.05) : Colors.black.withOpacityCompat(0.05)))),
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

  Widget _buildFilterRow(bool isDark, Color textColor) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: ['Todos', 'Efectivo', 'Tarjeta', 'Yape', 'ANULADOS'].map((f) => Padding(
          padding: const EdgeInsets.only(left: 8),
          child: ChoiceChip(
            label: Text(f.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            selected: historyFilter == f,
            onSelected: (val) { if (val) onFilterChanged(f); },
            backgroundColor: Colors.transparent,
            selectedColor: isDark ? Colors.white.withOpacityCompat(0.1) : Colors.black.withOpacityCompat(0.05),
            labelStyle: TextStyle(color: historyFilter == f ? textColor : textColor.withOpacityCompat(0.3)),
            side: BorderSide(color: historyFilter == f ? textColor.withOpacityCompat(0.1) : Colors.transparent),
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildHistoryRow(OrderModel o, bool isDark, Color textColor) {
    final bool isCancelled = o.status == 'cancelled';
    final Color statusColor = isCancelled ? AppColors.red : (o.isDelivery ? Colors.orange : AppColors.green);
    final IconData statusIcon = isCancelled ? Icons.cancel_outlined : (o.isDelivery ? Icons.shopping_bag_outlined : Icons.check_circle_rounded);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: isDark ? Colors.white.withOpacityCompat(0.02) : Colors.black.withOpacityCompat(0.015), borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor, size: 24),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text((o.isDelivery ? (o.customerName ?? 'PARA LLEVAR') : 'MESA ${o.tableNumber}').toUpperCase(), style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 13)),
              Text(
                isCancelled 
                  ? 'ANULADO: ${(o.toJson()['cancelReason'] ?? 'Sin motivo').toUpperCase()}'
                  : 'COBRADO CON ${o.paymentMethod!.toUpperCase()}', 
                style: TextStyle(color: isCancelled ? AppColors.red.withOpacityCompat(0.7) : textColor.withOpacityCompat(0.3), fontSize: 9, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const Spacer(),
          Text('S/ ${o.total.toStringAsFixed(2)}', style: TextStyle(color: isCancelled ? textColor.withOpacityCompat(0.5) : textColor, fontWeight: FontWeight.w900, fontSize: 16, decoration: isCancelled ? TextDecoration.lineThrough : null)),
          const SizedBox(width: 16),
          IconButton(onPressed: () => onShowDetail(o), icon: Icon(Icons.visibility_rounded, color: textColor.withOpacityCompat(0.2), size: 18)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, Color textColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: isDark ? Colors.white.withOpacityCompat(0.02) : Colors.black.withOpacityCompat(0.02), shape: BoxShape.circle), child: Icon(Icons.history_rounded, color: textColor.withOpacityCompat(0.1), size: 48)),
          const SizedBox(height: 16),
          Text('NO HAY VENTAS REGISTRADAS', style: TextStyle(color: textColor.withOpacityCompat(0.2), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        ],
      ),
    );
  }
}
