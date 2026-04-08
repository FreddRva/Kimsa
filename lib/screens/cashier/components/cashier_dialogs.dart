import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/providers/config_provider.dart';
import 'package:kimsa/data/models/order_model.dart';
import 'package:kimsa/services/printing_service.dart';

class CashierDialogs {
  // --- DIÁLOGO BASE CON DISEÑO RESPONSIVO (SIN OVERFLOW) ---
  static Widget buildGlassDialog(BuildContext context, {required String title, required Widget content}) {
    final size = MediaQuery.sizeOf(context);
    final isMobile = size.width < 600;

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
      child: Center(
        child: Container(
          // ANCHO DINÁMICO: 420 en desktop, 90% en móviles para evitar overflow
          width: isMobile ? size.width * 0.92 : 420,
          margin: const EdgeInsets.symmetric(vertical: 24),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.75), // Dark Premium
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 40, offset: const Offset(0, 20))
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppColors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.auto_fix_high_rounded, color: AppColors.red, size: 18),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          title.toUpperCase(), 
                          style: const TextStyle(
                            color: Colors.white, 
                            fontSize: 11, 
                            fontWeight: FontWeight.w900, 
                            letterSpacing: 2
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context), 
                        icon: Icon(Icons.close_rounded, color: Colors.white.withOpacity(0.3), size: 18)
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(isMobile ? 24 : 32),
                  child: content,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void showPaymentOptions(BuildContext context, OrderModel order, int selectedPaymentIndex, bool isInvoicing, Function(OrderModel, String, {required bool printReceipt, String? docType, String? docNumber, String? custName}) onProcess) {
    final methods = ['Efectivo', 'Tarjeta', 'Yape'];
    final method = methods[selectedPaymentIndex];
    final nameController = TextEditingController(text: order.customerName ?? '');
    String selectedDoc = 'Boleta';
    final docController = TextEditingController();

    // FLUJO SIN FACTURACIÓN (TICKET INTERNO)
    if (!isInvoicing) {
      if (method != 'Efectivo') {
        showCulqiSimulation(context, order, method, (o, m, {required bool printReceipt, String? docType, String? docNumber, String? custName}) {
          onProcess(o, m, printReceipt: false, docType: 'Ticket', docNumber: '', custName: nameController.text.trim());
        });
      } else {
        showRemotePrinterSimulation(context, order, (updatedOrder) {
          onProcess(updatedOrder, method, printReceipt: true, docType: 'Ticket', docNumber: '', custName: nameController.text.trim());
        });
      }
      return;
    }

    String? docError;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => buildGlassDialog(
          context,
          title: 'EMISIÓN DE COMPROBANTE',
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('S/ ${order.total.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w900, fontSize: 32)),
                const SizedBox(height: 24),

                // FILA DE BOTONES RESPONSIVA (BOLETA / FACTURA)
                Row(
                  children: [
                    _buildDocTypeBtn('Boleta', selectedDoc, (val) => setDialogState(() {
                      selectedDoc = val;
                      docError = null;
                    })),
                    const SizedBox(width: 8),
                    _buildDocTypeBtn('Factura', selectedDoc, (val) => setDialogState(() {
                      selectedDoc = val;
                      docError = null;
                    })),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: docController,
                  keyboardType: TextInputType.number,
                  onChanged: (val) {
                    if (docError != null) setDialogState(() => docError = null);
                  },
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: selectedDoc == 'Boleta' ? 'DNI del Cliente' : 'RUC de la Empresa',
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                    errorText: docError,
                    errorStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
                    prefixIcon: Icon(selectedDoc == 'Boleta' ? Icons.badge_rounded : Icons.business_rounded, color: docError != null ? Colors.red : AppColors.green),
                    enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.white12), borderRadius: BorderRadius.circular(12)),
                    focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: AppColors.green), borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'NOMBRE (OPCIONAL)',
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                    prefixIcon: Icon(Icons.person_outline, color: Colors.white.withOpacity(0.3)),
                    enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Colors.white12), borderRadius: BorderRadius.circular(12)),
                    focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: AppColors.green), borderRadius: BorderRadius.circular(12)),
                  ),
                ),

                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () { 
                      final doc = docController.text.trim();
                      if (doc.isEmpty) { setDialogState(() => docError = 'CAMPO OBLIGATORIO'); return; }
                      if (selectedDoc == 'Boleta' && doc.length != 8) { setDialogState(() => docError = 'DNI DE 8 DÍGITOS'); return; }
                      if (selectedDoc == 'Factura' && doc.length != 11) { setDialogState(() => docError = 'RUC DE 11 DÍGITOS'); return; }

                      Navigator.pop(context);
                      showRemotePrinterSimulation(context, order, (updatedOrder) {
                        onProcess(
                          updatedOrder, method, printReceipt: true,
                          docType: selectedDoc, docNumber: doc,
                          custName: nameController.text.trim(),
                        ); 
                      });
                    }, 
                    icon: const Icon(Icons.account_balance_rounded, size: 20),
                    label: Text('EMITIR $selectedDoc'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.pop(context), 
                  child: Text('VOLVER', style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11, fontWeight: FontWeight.bold))
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void showCulqiSimulation(BuildContext context, OrderModel order, String mode, Function(OrderModel, String, {required bool printReceipt, String? docType, String? docNumber, String? custName}) onProcess) {
    bool isProcessing = true;
    bool isAborted = false;
    final Color modeColor = mode == 'Yape' ? Colors.purple : Colors.orange;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          if (isProcessing && !isAborted) {
            Future.delayed(const Duration(seconds: 4), () { if (context.mounted && !isAborted) setDialogState(() => isProcessing = false); });
          } else if (!isProcessing && !isAborted) {
            Future.delayed(const Duration(seconds: 2), () {
              if (context.mounted && !isAborted) { Navigator.pop(context); onProcess(order, mode, printReceipt: false); }
            });
          }

          return buildGlassDialog(
            context,
            title: 'CONEXIÓN CULQI',
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isProcessing) ...[
                  const SizedBox(height: 10),
                  CircularProgressIndicator(color: modeColor, strokeWidth: 5),
                  const SizedBox(height: 32),
                  const Text('PROCESANDO PAGO...', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Text('S/ ${order.total.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () { isAborted = true; Navigator.pop(context); }, 
                    child: const Text('CANCELAR', style: TextStyle(color: AppColors.red)),
                  ),
                ] else ...[
                  const Icon(Icons.check_circle_rounded, color: AppColors.green, size: 80),
                  const SizedBox(height: 24),
                  const Text('¡PAGO APROBADO!', style: TextStyle(color: AppColors.green, fontSize: 24, fontWeight: FontWeight.w900)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  static void showRemotePrinterSimulation(BuildContext context, OrderModel order, Function(OrderModel) onComplete) {
    bool isTransmitting = true;
    bool isAborted = false;
    final config = context.read<ConfigProvider>().config;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          if (isTransmitting && !isAborted) {
            PrintingService.sendToRemoteTerminal(order, config).then((_) { if (context.mounted && !isAborted) setDialogState(() => isTransmitting = false); });
          } else if (!isTransmitting && !isAborted) {
            Future.delayed(const Duration(seconds: 1), () { if (context.mounted && !isAborted) { Navigator.pop(context); onComplete(order); } });
          }

          return buildGlassDialog(
            context,
            title: 'IMPRESORA REMOTA',
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isTransmitting) ...[
                  const Icon(Icons.wifi_tethering_rounded, color: Colors.blue, size: 50),
                  const SizedBox(height: 20),
                  const Text('ENVIANDO TICKET...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  const LinearProgressIndicator(color: Colors.blue),
                ] else ...[
                  const Icon(Icons.print_rounded, color: AppColors.green, size: 60),
                  const SizedBox(height: 20),
                  const Text('¡TICKET IMPRESO!', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w900, fontSize: 18)),
                ],
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  static void showCloseShiftDialog(BuildContext context, List<OrderModel> orders, double total, double cash, double card, double digital) {
    showDialog(
      context: context,
      builder: (context) => buildGlassDialog(
        context,
        title: 'CERRAR TURNO',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_reset_rounded, color: AppColors.red, size: 64),
            const SizedBox(height: 24),
            const Text('¿FINALIZAR JORNADA?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  await PrintingService.printDailySummary(orders: orders, cancelledOrders: context.read<OrderProvider>().cancelledOrders, total: total, cash: cash, card: card, digital: digital);
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.red, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 20), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('CERRAR Y EXPORTAR REPORTES'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void showTicketDetail(BuildContext context, OrderModel order) {
    showDialog(
      context: context,
      builder: (context) => buildGlassDialog(
        context,
        title: 'DETALLE DE VENTA',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...order.items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${item.quantity}x ${item.productName.toUpperCase()}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                  Text('S/ ${item.totalItemPrice.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
            )).toList(),
            const Divider(color: Colors.white10, height: 32),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('TOTAL', style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w900)), Text('S/ ${order.total.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 24))]),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => Navigator.pop(context), style: ElevatedButton.styleFrom(backgroundColor: Colors.white12, foregroundColor: Colors.white, padding: const EdgeInsets.all(16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text('CERRAR'))),
          ],
        ),
      ),
    );
  }

  static Widget _buildDocTypeBtn(String label, String selected, Function(String) onSelect) {
    final bool isActive = selected == label;
    return Expanded(
      child: GestureDetector(
        onTap: () => onSelect(label),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? AppColors.green : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label.toUpperCase(), textAlign: TextAlign.center, style: TextStyle(color: isActive ? Colors.white : Colors.white60, fontSize: 10, fontWeight: FontWeight.w900)),
        ),
      ),
    );
  }
}
