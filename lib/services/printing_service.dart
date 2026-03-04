import 'package:flutter/material.dart';
import '../data/models/order_model.dart';
import 'package:intl/intl.dart';

/// Servicio genérico para impresión de boletas/tickets térmicos.
/// Diseñado para ser integrado fácilmente con librerías como `sunmi_printer_plus` o `esc_pos_printer` en el futuro.
class PrintingService {
  
  /// Inicia la conexión con la impresora (Bluetooth, Red o interna Sunmi)
  static Future<bool> connect() async {
    debugPrint('🖨️ Intentando conectar con la impresora térmica...');
    // TODO: Implementar conexión real con el SDK de la impresora
    await Future.delayed(const Duration(milliseconds: 500));
    return true; // Simula conexión exitosa
  }

  /// Imprime el ticket de una orden pagada
  static Future<void> printReceipt(OrderModel order, {String? paymentMethod}) async {
    debugPrint('🖨️ Iniciando impresión de ticket para la Mesa ${order.tableNumber}...');
    
    // --- ESTRUCTURA GENÉRICA DEL TICKET (ESC/POS) ---
    
    // 1. Cabecera (Alineado al centro)
    _printLine('--------------------------------', align: 'center');
    _printLine('RESTAURANTE KIMSA', align: 'center', bold: true, size: 'large');
    _printLine('Av. Ejemplo 123, Ciudad', align: 'center');
    _printLine('RUC: 20123456789', align: 'center');
    _printLine('--------------------------------', align: 'center');
    
    // 2. Metadatos de la orden
    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(order.paidAt ?? DateTime.now());
    _printLine('Fecha: $dateStr');
    _printLine('Ticket: #${order.id.substring(0, 8).toUpperCase()}');
    if (order.isDelivery) {
      _printLine('Para llevar: ${order.customerName ?? 'Cliente'}');
    } else {
      _printLine('Mesa: ${order.tableNumber}');
    }
    _printLine('--------------------------------', align: 'center');

    
    // 3. Detalles de los productos
    _printLine('CANT | DESCRIPCION      | TOTAL', bold: true);
    for (var item in order.items) {
      final cant = item.quantity.toString().padRight(4);
      final desc = item.productName.length > 15 
          ? '${item.productName.substring(0, 15)}..' 
          : item.productName.padRight(17);
      final total = 'S/ ${item.totalItemPrice.toStringAsFixed(2)}'.padLeft(8);
      
      _printLine('$cant $desc $total');
      
      if (item.notes != null && item.notes!.isNotEmpty) {
        _printLine('  *Nota: ${item.notes!}');
      }
    }
    _printLine('--------------------------------', align: 'center');
    
    // 4. Totales
    _printLine('TOTAL:         S/ ${order.total.toStringAsFixed(2)}'.padLeft(32), bold: true, size: 'large');
    
    _printLine('');
    final finalPaymentMethod = paymentMethod ?? order.paymentMethod ?? 'Efectivo';
    _printLine('Metodo de Pago: $finalPaymentMethod'.padLeft(32));
    _printLine('--------------------------------', align: 'center');
    
    // 5. Pie de página
    _printLine('¡Gracias por su preferencia!', align: 'center', bold: true);
    _printLine('Vuelva pronto', align: 'center');
    _printLine('\n\n\n'); // Espacio para el corte de papel
    
    // TODO: Comandos reales de corte de papel y apertura de cajón monedero
    debugPrint('🖨️ Impresión finalizada (Corte de papel)');
  }

  /// Función auxiliar para simular el envío de comandos a la impresora
  static void _printLine(String text, {String align = 'left', bool bold = false, String size = 'normal'}) {
    // Aquí irían los comandos ESC/POS reales. Por ahora solo imprimimos en consola.
    debugPrint('[TICKET] $text');
  }
}
