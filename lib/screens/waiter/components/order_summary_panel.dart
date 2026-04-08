import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/data/models/order_model.dart';
import 'package:provider/provider.dart';

class OrderSummaryPanel extends StatelessWidget {
  final OrderProvider orderProvider;
  final Function(OrderItem) onShowNotes;
  final Function() onSendOrder;
  final bool isMobile;

  const OrderSummaryPanel({
    super.key,
    required this.orderProvider,
    required this.onShowNotes,
    required this.onSendOrder,
    this.isMobile = false,
  });

  @override
  Widget build(BuildContext context) {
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
          child: SafeArea(
          top: false, bottom: isMobile,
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
                  itemCount: orderProvider.currentItems.length,
                  itemBuilder: (context, i) {
                    final item = orderProvider.currentItems[i];
                    return _buildOrderItem(context, item, isDark, textColor);
                  },
                ),
              ),
              _buildFooter(isDark, textColor),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _buildOrderItem(BuildContext context, OrderItem item, bool isDark, Color textColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.02) : AppColors.background.withOpacity(0.5), 
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey.withOpacity(0.3))
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: () => onShowNotes(item),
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
              _buildQtyBtn(Icons.remove, () => orderProvider.removeItem(item.productId, notes: item.notes, productName: item.productName), isDark),
              const SizedBox(width: 8),
              Text('${item.quantity}', style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 14)),
              const SizedBox(width: 8),
              _buildQtyBtn(Icons.add, () => orderProvider.incrementItem(item.productId, notes: item.notes, productName: item.productName), isDark),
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

  Widget _buildFooter(bool isDark, Color textColor) {
    return Container(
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
              Text('S/ ${orderProvider.total.toStringAsFixed(2)}', 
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
          if (orderProvider.currentItems.isNotEmpty)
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
                onPressed: onSendOrder, 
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
    );
  }
}
