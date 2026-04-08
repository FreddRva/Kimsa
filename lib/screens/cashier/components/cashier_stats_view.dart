import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/providers/config_provider.dart';
import 'package:kimsa/services/printing_service.dart';
import 'package:kimsa/data/models/order_model.dart';

extension _ColorOpacityCompat on Color {
  Color withOpacityCompat(double opacity) {
    final a = (opacity * 255).round().clamp(0, 255).toInt();
    return withAlpha(a);
  }
}

class CashierStatsView extends StatelessWidget {
  final bool isMobile;
  final Function(List<OrderModel>, double, double, double, double) onShowCloseShift;

  const CashierStatsView({
    super.key,
    required this.isMobile,
    required this.onShowCloseShift,
  });

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final paidOrders = orderProvider.paidOrders;
    final cancelledOrders = orderProvider.cancelledOrders;
    final isDark = context.watch<ThemeProvider>().isDarkMode('cashier');
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    double cash = 0, culqi = 0;
    for (var o in paidOrders) {
      if (o.paymentMethod == 'Efectivo') cash += o.total;
      else culqi += o.total;
    }
    final total = cash + culqi;
    final totalCancelled = cancelledOrders.fold(0.0, (sum, o) => sum + o.total);

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 12 : 40),
      child: Column(
        children: [
          Row(
            children: [
              _buildStatCard(isDark, textColor, 'EFECTIVO', cash, Icons.payments_rounded, Colors.green),
              const SizedBox(width: 16),
              _buildStatCard(isDark, textColor, 'CULQI (TERMINAL)', culqi, Icons.credit_card_rounded, Colors.orange),
              const SizedBox(width: 16),
              _buildStatCard(isDark, textColor, 'ANULADO', totalCancelled, Icons.cancel_outlined, AppColors.red),
            ],
          ),
          const SizedBox(height: 24),
          _buildTotalCard(isDark, textColor, total, isMobile),
          const SizedBox(height: 24),
          _buildActionButtons(context, paidOrders, total, cash, culqi, isDark, textColor, isMobile),
        ],
      ),
    );
  }

  Widget _buildStatCard(bool isDark, Color textColor, String title, double amount, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacityCompat(0.02) : Colors.white, 
          borderRadius: BorderRadius.circular(24), 
          border: Border.all(color: isDark ? Colors.white.withOpacityCompat(0.08) : Colors.black.withOpacityCompat(0.05)), 
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacityCompat(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)),
            const SizedBox(height: 16),
            Text(title, style: TextStyle(color: textColor.withOpacityCompat(0.3), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            const SizedBox(height: 4),
            Text('S/ ${amount.toStringAsFixed(2)}', style: TextStyle(color: textColor, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalCard(bool isDark, Color textColor, double total, bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 24 : 48),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacityCompat(0.02) : Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: isDark ? Colors.white.withOpacityCompat(0.08) : Colors.black.withOpacityCompat(0.05)),
      ),
      child: isMobile 
        ? Column(children: [
            Text('TOTAL RECAUDADO HOY', style: TextStyle(color: textColor.withOpacityCompat(0.4), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
            const SizedBox(height: 8),
            Text('S/ ${total.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.green, fontSize: 32, fontWeight: FontWeight.w900)),
          ])
        : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('TOTAL RECAUDADO HOY', style: TextStyle(color: textColor, fontSize: 24, fontWeight: FontWeight.w200, letterSpacing: 4)),
              Text('BALANCE GENERAL DE VENTAS', style: TextStyle(color: textColor.withOpacityCompat(0.3), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            ]),
            Text('S/ ${total.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.green, fontSize: 56, fontWeight: FontWeight.w900)),
          ]),
    );
  }

  Widget _buildActionButtons(BuildContext context, List<OrderModel> orders, double total, double cash, double culqi, bool isDark, Color textColor, bool isMobile) {
    final cancelledOrders = context.read<OrderProvider>().cancelledOrders;
    VoidCallback onPrint = () => PrintingService.printDailySummary(
      orders: orders, 
      cancelledOrders: cancelledOrders,
      total: total, 
      cash: cash, 
      card: 0, // Legacy
      digital: culqi, // Mapping to digital/secondary
      config: context.read<ConfigProvider>().config
    );
    VoidCallback onFinish = () => onShowCloseShift(orders, total, cash, 0, culqi);

    return isMobile 
      ? Column(children: [
          _buildBtn(onPrint, Icons.print_rounded, 'IMPRIMIR RESUMEN', isDark, textColor, isOutlined: true),
          const SizedBox(height: 12),
          _buildBtn(onFinish, Icons.lock_rounded, 'CERRAR TURNO Y CAJA', isDark, textColor, isOutlined: false),
        ])
      : Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          _buildBtn(onPrint, Icons.print_rounded, 'IMPRIMIR RESUMEN', isDark, textColor, isOutlined: true),
          const SizedBox(width: 24),
          _buildBtn(onFinish, Icons.lock_rounded, 'CERRAR TURNO Y CAJA', isDark, textColor, isOutlined: false),
        ]);
  }

  Widget _buildBtn(VoidCallback onTap, IconData icon, String label, bool isDark, Color textColor, {required bool isOutlined}) {
    if (isOutlined) {
      return OutlinedButton.icon(
        onPressed: onTap, icon: Icon(icon, size: 20), label: Text(label), 
        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 22), foregroundColor: textColor.withOpacityCompat(0.6), side: BorderSide(color: isDark ? Colors.white.withOpacityCompat(0.1) : Colors.black.withOpacityCompat(0.1)))
      );
    }
    return ElevatedButton.icon(
      onPressed: onTap, icon: Icon(icon, size: 20), label: Text(label), 
      style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 22))
    );
  }
}
