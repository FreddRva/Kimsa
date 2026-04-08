import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/data/models/order_model.dart';

class PaymentDetailPanel extends StatefulWidget {
  final OrderModel? order;
  final int selectedPaymentIndex;
  final bool isMobile;
  final bool isStandalone;
  final Function(int) onPaymentMethodSelected;
  final Function(OrderModel, bool) onShowPaymentOptions;

  const PaymentDetailPanel({
    super.key,
    required this.order,
    required this.selectedPaymentIndex,
    required this.isMobile,
    required this.isStandalone,
    required this.onPaymentMethodSelected,
    required this.onShowPaymentOptions,
  });

  @override
  State<PaymentDetailPanel> createState() => _PaymentDetailPanelState();
}

class _PaymentDetailPanelState extends State<PaymentDetailPanel> {
  bool _isInvoicingEnabled = false;
  double _pressProgress = 0.0;
  bool _isPressing = false;
  DateTime? _startTime;

  void _onPressStart() {
    if (widget.order?.status == 'preparing') return;
    setState(() {
      _isPressing = true;
      _pressProgress = 0.0;
      _startTime = DateTime.now();
    });
    _updateProgress();
  }

  void _onPressEnd() {
    setState(() {
      _isPressing = false;
      _pressProgress = 0.0;
    });
  }

  void _updateProgress() {
    if (!_isPressing || _startTime == null) return;

    final elapsed = DateTime.now().difference(_startTime!).inMilliseconds;
    final progress = (elapsed / 2000).clamp(0.0, 1.0);

    setState(() => _pressProgress = progress);

    if (progress >= 1.0) {
      _onPressEnd();
      widget.onShowPaymentOptions(widget.order!, _isInvoicingEnabled);
    } else {
      Future.delayed(const Duration(milliseconds: 50), _updateProgress);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color textColor = Colors.white;
    final Color panelBg = widget.isMobile ? const Color(0xFF111827) : Colors.transparent;

    if (widget.order == null) {
      return Container(
        height: widget.isStandalone ? 200 : null,
        decoration: BoxDecoration(
          color: panelBg,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: _buildEmptyState(textColor),
      );
    }

    // --- DISEÑO CONDICIONAL: SEPARACIÓN MÓVIL VS DESKTOP ---
    if (widget.isMobile) {
      return _buildMobileLayout(context, textColor, panelBg);
    } else {
      return _buildDesktopLayout(context, textColor, panelBg);
    }
  }

  // --- LAYOUT MÓVIL: ULTRA-ESTABLE (TODO DENTRO DE LISTVIEW) ---
  Widget _buildMobileLayout(BuildContext context, Color textColor, Color panelBg) {
    return Container(
      constraints: BoxConstraints(
        minHeight: MediaQuery.of(context).size.height * 0.5,
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Material(
        color: Colors.transparent,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(context, textColor),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  children: [
                    ...widget.order!.items.map((item) => _buildReceiptLine(item, textColor)).toList(),
                    if (widget.order!.items.isEmpty)
                       Center(child: Padding(
                         padding: const EdgeInsets.symmetric(vertical: 20),
                         child: Text('SIN ARTÍCULOS', style: TextStyle(color: textColor.withOpacity(0.3))),
                       )),
                    const SizedBox(height: 12),
                    const Divider(color: Colors.white10),
                    const SizedBox(height: 12),
                    _buildPricingAndActions(context, textColor),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- LAYOUT DESKTOP: PREMIUM (HEADER Y FOOTER FIJOS) ---
  Widget _buildDesktopLayout(BuildContext context, Color textColor, Color panelBg) {
    return Container(
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          _buildHeader(context, textColor),
          
          // Centro Scrolleable (Items)
          Expanded(
            child: widget.order!.items.isEmpty
              ? Center(child: Text('SIN ARTÍCULOS', style: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.bold)))
              : ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: widget.order!.items.length,
                  itemBuilder: (context, i) => _buildReceiptLine(widget.order!.items[i], textColor),
                ),
          ),
          
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: widget.isMobile ? Colors.black26 : Colors.white.withOpacity(0.03),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
            child: _buildPricingAndActions(context, textColor),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white10))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.receipt_long_rounded, color: AppColors.red.withOpacity(0.8), size: 20),
              const SizedBox(width: 12),
              Text('RESUMEN DE COMANDA', style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            ],
          ),
          IconButton(
            onPressed: () => _showCancelDialog(context),
            icon: const Icon(Icons.delete_forever_rounded, color: AppColors.red),
            tooltip: 'Anular Pedido',
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptLine(OrderItem item, Color textColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(6)
            ),
            child: Text('${item.quantity}x', style: TextStyle(color: textColor.withOpacity(0.6), fontWeight: FontWeight.w900, fontSize: 11))
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(item.productName.toUpperCase(), style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5))),
          Text('S/ ${item.totalItemPrice.toStringAsFixed(2)}', style: TextStyle(color: textColor, fontSize: 13, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _buildPricingAndActions(BuildContext context, Color textColor) {
    final bool canPay = widget.order!.status != 'paid' && widget.order!.status != 'cancelled';
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildPriceRow('SUBTOTAL', widget.order!.total / 1.18, textColor),
        const SizedBox(height: 8),
        _buildPriceRow('IGV (18%)', widget.order!.total - (widget.order!.total / 1.18), textColor),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('TOTAL', style: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 2)),
            Text('S/ ${widget.order!.total.toStringAsFixed(2)}', style: TextStyle(color: canPay ? AppColors.green : textColor, fontWeight: FontWeight.w900, fontSize: widget.isMobile ? 28 : 34, letterSpacing: -1)),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            _buildMethodBtn(0, Icons.payments_rounded, 'EFECTIVO', AppColors.green, textColor),
            const SizedBox(width: 8),
            _buildMethodBtn(1, Icons.credit_card_rounded, 'TARJETA', Colors.orange, textColor),
            const SizedBox(width: 8),
            _buildMethodBtn(2, Icons.qr_code_rounded, 'YAPE', Colors.purple, textColor),
          ],
        ),
        const SizedBox(height: 20),
        CheckboxListTile(
          value: _isInvoicingEnabled,
          onChanged: (val) => setState(() => _isInvoicingEnabled = val ?? false),
          title: Text(
            'EMITIR COMPROBANTE', 
            style: TextStyle(color: textColor.withOpacity(0.7), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5),
          ),
          secondary: Icon(Icons.description_rounded, color: _isInvoicingEnabled ? AppColors.green : textColor.withOpacity(0.2), size: 20),
          activeColor: AppColors.green,
          contentPadding: EdgeInsets.zero,
          dense: true,
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onLongPressStart: (_) => _onPressStart(),
          onLongPressEnd: (_) => _onPressEnd(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            height: 60,
            decoration: BoxDecoration(
              color: canPay 
                ? (_isPressing ? AppColors.green.withOpacity(0.8) : AppColors.green) 
                : Colors.white10,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (_isPressing)
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: _pressProgress,
                      child: Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16))),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center, 
                  children: [
                    Icon(_isPressing ? Icons.timer_rounded : (canPay ? Icons.check_circle_outline_rounded : Icons.lock_outline_rounded), color: Colors.white, size: 22), 
                    const SizedBox(width: 12), 
                    Text(
                      _isPressing ? 'MANTÉN 2s...' : (canPay ? 'MANTENER PARA COBRAR' : 'PAGADO'), 
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 12)
                    )
                  ]
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showCancelDialog(BuildContext context) {
    String? selectedReason;
    final List<String> reasons = ['Error de mozo', 'Falta de stock', 'Cliente se retiró', 'Prueba'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1F2937),
        title: const Text('Anular Pedido', style: TextStyle(color: Colors.white)),
        content: DropdownButtonFormField<String>(
          dropdownColor: const Color(0xFF1F2937),
          value: selectedReason,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(labelText: 'Motivo', labelStyle: TextStyle(color: Colors.white70)),
          items: reasons.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
          onChanged: (val) => selectedReason = val,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCELAR')),
          ElevatedButton(
            onPressed: () {
              if (selectedReason != null) {
                Navigator.pop(context);
                context.read<OrderProvider>().cancelOrder(widget.order!.id, selectedReason!);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            child: const Text('ANULAR'),
          ),
        ],
      ),
    );
  }

  Widget _buildMethodBtn(int index, IconData icon, String label, Color accentColor, Color textColor) {
    bool isSel = widget.selectedPaymentIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => widget.onPaymentMethodSelected(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSel ? accentColor.withOpacity(0.1) : Colors.white.withOpacity(0.02), 
            borderRadius: BorderRadius.circular(16), 
            border: Border.all(color: isSel ? accentColor : Colors.white.withOpacity(0.05))
          ),
          child: Column(children: [
            Icon(icon, color: isSel ? accentColor : textColor.withOpacity(0.2), size: 20), 
            const SizedBox(height: 6), 
            Text(label, style: TextStyle(color: isSel ? textColor : textColor.withOpacity(0.3), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1))
          ]),
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, double amount, Color textColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
        Text('S/ ${amount.toStringAsFixed(2)}', style: TextStyle(color: textColor.withOpacity(0.7), fontSize: 11, fontWeight: FontWeight.w900)),
      ],
    );
  }

  Widget _buildEmptyState(Color textColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant_menu_rounded, color: textColor.withOpacity(0.1), size: 48),
          const SizedBox(height: 16),
          Text('SELECCIONA UNA MESA', style: TextStyle(color: textColor.withOpacity(0.3), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 2)),
        ],
      ),
    );
  }
}
