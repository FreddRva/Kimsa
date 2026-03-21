import 'package:flutter/material.dart';
import '../data/models/order_model.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart';

/// Servicio para impresión de boletas/tickets.
/// Genera un PDF del ticket y lo envía al diálogo de impresión del sistema (Windows).
/// Compatible con impresoras de tinta (Epson L3210) y térmicas (vía driver Windows).
class PrintingService {
  
  /// Inicia la conexión (En este modo PDF no es necesario conectar previamente)
  static Future<bool> connect() async {
    return true; 
  }

  /// Imprime el ticket de una orden pagada (Genera PDF y abre diálogo de impresión)
  static Future<void> printReceipt(OrderModel order, {String? paymentMethod}) async {
    debugPrint('📄 Generando PDF para ${order.documentType ?? 'TICKET'}...');

    final doc = pw.Document();

    // --- CÁLCULOS TRIBUTARIOS ---
    final double total = order.total;
    final double igvRate = 0.18;
    final double subtotal = total / (1 + igvRate);
    final double igvAmount = total - subtotal;
    final docType = order.documentType?.toUpperCase() ?? 'BOLETA DE VENTA';
    final docNum = order.documentNumber ?? 'B001-XXXXXXX';
    final dateStr = DateFormat('dd/MM/yyyy HH:mm:ss').format(order.paidAt ?? DateTime.now());

    // Cargar logotipo
    pw.MemoryImage? logoImage;
    try {
      final ByteData logoData = await rootBundle.load('assets/images/Logo.png');
      logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (e) {
      debugPrint('⚠️ No se pudo cargar el logo: $e');
    }

    // --- DISEÑO DEL TICKET (PDF) ---
    doc.addPage(
      pw.Page(
        pageFormat: const PdfPageFormat(58 * PdfPageFormat.mm, double.infinity, marginAll: 6 * PdfPageFormat.mm),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              if (logoImage != null)
                pw.Center(
                  child: pw.Container(
                    height: 40,
                    margin: const pw.EdgeInsets.only(bottom: 5),
                    child: pw.Image(logoImage),
                  ),
                ),
              pw.Center(child: pw.Text('RESTAURANTE KIMSA', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12))),
              pw.Center(child: pw.Text('KIMSA S.A.C.', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10))),
              pw.Center(child: pw.Text('RUC: 10428050938', style: const pw.TextStyle(fontSize: 8))),
              pw.Center(child: pw.Text('PROL. LIBERTAD N° 965-969', style: const pw.TextStyle(fontSize: 7), textAlign: pw.TextAlign.center)),
              pw.Divider(thickness: 0.5),
              
              pw.Center(child: pw.Text('$docType ELECTRÓNICA', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
              pw.Center(child: pw.Text(docNum, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9))),
              pw.Divider(thickness: 0.5),

              if (order.customerDocument != null && order.customerDocument!.isNotEmpty)
                pw.Text('${order.customerDocument!.length == 11 ? 'RUC' : 'DNI/CE'}: ${order.customerDocument}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('CLIENTE: ${order.customerName ?? 'PÚBLICO EN GENERAL'}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('FECHA: $dateStr', style: const pw.TextStyle(fontSize: 8)),
              if (!order.isDelivery) ...[
                pw.Text('MESA: ${order.tableNumber}', style: const pw.TextStyle(fontSize: 8)),
                pw.Text('MOZO: ${order.waiterName.toUpperCase()}', style: const pw.TextStyle(fontSize: 8)),
              ],
              pw.Divider(thickness: 0.5),

              // Detalles
              pw.Row(
                children: [
                  pw.Expanded(flex: 2, child: pw.Text('CANT', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(flex: 7, child: pw.Text('DESCRIPCIÓN', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(flex: 3, child: pw.Text('TOTAL', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.right)),
                ]
              ),
              pw.Divider(thickness: 0.2),
              ...order.items.map((item) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    children: [
                      pw.Expanded(flex: 2, child: pw.Text('${item.quantity}', style: const pw.TextStyle(fontSize: 7))),
                      pw.Expanded(flex: 7, child: pw.Text(item.productName, style: const pw.TextStyle(fontSize: 7))),
                      pw.Expanded(flex: 3, child: pw.Text(item.totalItemPrice.toStringAsFixed(2), style: const pw.TextStyle(fontSize: 7), textAlign: pw.TextAlign.right)),
                    ]
                  ),
                  if (item.notes != null && item.notes!.isNotEmpty)
                    pw.Padding(padding: const pw.EdgeInsets.only(left: 4), child: pw.Text('*${item.notes}', style: pw.TextStyle(fontSize: 6, fontStyle: pw.FontStyle.italic))),
                ]
              )),
              pw.Divider(thickness: 0.5),

              // Totales
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('GRAVADA:', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(subtotal.toStringAsFixed(2), style: const pw.TextStyle(fontSize: 8)),
                ]
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('IGV (18%):', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(igvAmount.toStringAsFixed(2), style: const pw.TextStyle(fontSize: 8)),
                ]
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 2),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('TOTAL:', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    pw.Text('S/ ${total.toStringAsFixed(2)}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                  ]
                ),
              ),
              
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 4),
                child: pw.Align(alignment: pw.Alignment.centerRight, child: pw.Text('Forma de Pago: ${paymentMethod ?? order.paymentMethod ?? 'Efectivo'}', style: const pw.TextStyle(fontSize: 7))),
              ),
              pw.Divider(thickness: 0.5),

              if (order.hash != null)
                pw.Text('HASH: ${order.hash}', style: const pw.TextStyle(fontSize: 5)),
              pw.Center(child: pw.Text('Representación impresa de la', style: const pw.TextStyle(fontSize: 7))),
              pw.Center(child: pw.Text('$docType ELECTRÓNICA', style: const pw.TextStyle(fontSize: 7))),
              pw.Center(child: pw.Text('Consulte en: www.kimsa.com.pe', style: const pw.TextStyle(fontSize: 7))),
              
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 10),
                child: pw.Center(child: pw.Text('¡Gracias por su preferencia!', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8))),
              ),
            ],
          );
        },
      ),
    );

    // 3. Enviar a impresora (Caja)
    try {
      final printers = await Printing.listPrinters();
      final String searchName = 'caja'.toLowerCase();
      
      Printer? targetPrinter;
      try {
        targetPrinter = printers.firstWhere(
          (p) => p.name.toLowerCase().contains(searchName) || p.url.toLowerCase().contains(searchName)
        );
      } catch (_) {}

      if (targetPrinter != null) {
        await Printing.directPrintPdf(
          printer: targetPrinter,
          onLayout: (PdfPageFormat format) async => doc.save(),
          name: 'Boleta_${docNum}',
        );
        debugPrint('🚀 Boleta enviada DIRECTAMENTE a ${targetPrinter.name}');
      } else {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => doc.save(),
          name: 'Ticket_${docNum}',
        );
        debugPrint('🖨️ Boleta enviada vía diálogo (No se halló impresora "Caja").');
      }
    } catch (e) {
      debugPrint('❌ Error al imprimir boleta: $e');
    }

    _printLine('--- COPIA DE CONSOLA ---', align: 'center');
    _printLine('TICKET: $docNum');
    _printLine('TOTAL: S/ ${total.toStringAsFixed(2)}');
  }

  /// Imprime el ticket para la COCINA (Comanda)
  /// Ahora soporta múltiples estaciones: genera un ticket por cada estación detectada.
  static Future<void> printKitchenTicket(OrderModel order) async {
    debugPrint('🖨️ Procesando Comandas de Cocina para Mesa ${order.tableNumber}...');

    // 1. Aplanar todos los ítems y sus componentes en una lista de instrucciones de impresión
    final List<Map<String, dynamic>> printableInstructions = [];
    for (var item in order.items) {
      if (item.components.isNotEmpty) {
        // En productos divididos, enviamos un ticket de "Solo Título" a la estación principal (C2)
        // para que ellos sepan que el plato existe, a menos que ya tengan un componente asignado.
        bool mainStationHasComponent = item.components.any((c) => c['station']?.toString() == item.station);
        if (!mainStationHasComponent) {
          printableInstructions.add({
            'productName': item.productName,
            'componentName': '', // Sin descripción de componente, solo el título
            'quantity': item.quantity,
            'station': item.station,
            'notes': item.notes,
            'isSplit': false, // Se imprime como ítem normal
            'isReference': false,
          });
        }

        for (var component in item.components) {
          printableInstructions.add({
            'productName': item.productName,
            'componentName': component['name'] ?? '',
            'quantity': item.quantity,
            'station': component['station']?.toString() ?? '1',
            'notes': item.notes,
            'isSplit': true,
            'isReference': false,
          });
        }
      } else {
        printableInstructions.add({
          'productName': item.productName,
          'componentName': '',
          'quantity': item.quantity,
          'station': item.station,
          'notes': item.notes,
          'isSplit': false,
          'isReference': false,
        });
      }
    }

    final stations = printableInstructions.map((i) => i['station'].toString()).toSet().toList();
    stations.sort();

    for (String station in stations) {
      final stationInstructions = printableInstructions.where((i) => i['station'] == station).toList();
      if (stationInstructions.isEmpty) continue;

      debugPrint('🖨️ Generando Ticket para ESTACIÓN $station...');
      final doc = pw.Document();
      final dateStr = DateFormat('HH:mm:ss').format(DateTime.now());

      doc.addPage(
        pw.Page(
          pageFormat: const PdfPageFormat(58 * PdfPageFormat.mm, double.infinity, marginAll: 6 * PdfPageFormat.mm),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text('COCINA $station', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16)),
                ),
                pw.Center(
                  child: pw.Text(order.isDelivery ? 'PARA LLEVAR' : 'MESA: ${order.tableNumber}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                ),
                pw.Divider(thickness: 1.5),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('HORA: $dateStr', style: const pw.TextStyle(fontSize: 9)),
                    pw.Text('MOZO: ${order.waiterName.toUpperCase()}', style: const pw.TextStyle(fontSize: 9)),
                  ]
                ),
                pw.Divider(thickness: 1.5),
                
                // Lista de Platos o Componentes de esta estación
                ...stationInstructions.map((instr) {
                  final bool isSplit = instr['isSplit'] == true;
                  return pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 8),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.SizedBox(
                              width: 25,
                              child: pw.Text('${instr['quantity']}x', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 15)),
                            ),
                            pw.Expanded(
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(instr['productName'].toString().toUpperCase(), 
                                    style: pw.TextStyle(
                                      fontWeight: pw.FontWeight.bold, 
                                      fontSize: 14,
                                    )),
                                  if (isSplit && instr['componentName'].toString().isNotEmpty)
                                    pw.Text(
                                      ' > ${instr['componentName'].toString().toUpperCase()}', 
                                      style: pw.TextStyle(
                                        fontWeight: pw.FontWeight.bold, 
                                        fontSize: 11, 
                                        fontStyle: pw.FontStyle.italic,
                                      )),
                                ],
                              ),
                            ),
                          ]
                        ),
                        if (instr['notes'] != null && instr['notes']!.toString().isNotEmpty)
                          pw.Padding(
                            padding: const pw.EdgeInsets.only(left: 20, top: 2),
                            child: pw.Text(
                              'NOTA: ${instr['notes']}', 
                              style: pw.TextStyle(fontSize: 11, fontStyle: pw.FontStyle.italic, fontWeight: pw.FontWeight.bold)),
                          ),
                      ]
                    ),
                  );
                }),
                
                pw.Divider(thickness: 1),
                pw.Center(
                  child: pw.Text('*** ESTACIÓN $station ***', style: const pw.TextStyle(fontSize: 9)),
                ),
              ],
            );
          },
        ),
      );

      try {
        final printers = await Printing.listPrinters();
        final String searchName = 'Cocina $station'.toLowerCase();
        
        Printer? targetPrinter;
        try {
          targetPrinter = printers.firstWhere(
            (p) => p.name.toLowerCase().contains(searchName) || 
                   p.url.toLowerCase().contains(searchName)
          );
        } catch (_) {
          debugPrint('⚠️ No se encontró impresora con nombre "$searchName".');
        }

        if (targetPrinter != null) {
          await Printing.directPrintPdf(
            printer: targetPrinter,
            onLayout: (PdfPageFormat format) async => doc.save(),
            name: 'Comanda_Estacion_${station}_Mesa_${order.tableNumber}',
          );
          debugPrint('🚀 Comanda enviada DIRECTAMENTE a ${targetPrinter.name}');
        } else {
          await Printing.layoutPdf(
            onLayout: (PdfPageFormat format) async => doc.save(),
            name: 'Comanda_Estacion_${station}_Mesa_${order.tableNumber}',
          );
          debugPrint('🖨️ Comanda de Estación $station enviada vía diálogo (No se halló "Cocina $station").');
        }
      } catch (e) {
        debugPrint('❌ Error al imprimir comanda de estación $station: $e');
      }
    }
  }

  /// Genera e imprime un reporte de cierre de caja / resumen diario.
  static Future<void> printDailySummary({
    required List<OrderModel> orders,
    required double total,
    required double cash,
    required double card,
    required double digital,
  }) async {
    debugPrint('📊 Generando Reporte de Cierre de Caja...');

    final doc = pw.Document();
    final dateStr = DateFormat('dd/MM/yyyy').format(DateTime.now());
    final timeStr = DateFormat('HH:mm:ss').format(DateTime.now());

    // Cargar logotipo para el reporte
    pw.MemoryImage? logoImage;
    try {
      final ByteData logoData = await rootBundle.load('assets/images/Logo.png');
      logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (e) {
      debugPrint('⚠️ No se pudo cargar el logo para reporte: $e');
    }

    // --- CÁLCULO DE TOP PRODUCTOS ---
    final Map<String, int> productSales = {};
    for (var order in orders) {
      for (var item in order.items) {
        productSales[item.productName] = (productSales[item.productName] ?? 0) + item.quantity;
      }
    }
    final sortedProducts = productSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topProducts = sortedProducts.take(10).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Row(
                    children: [
                      if (logoImage != null)
                        pw.Container(
                          height: 40,
                          margin: const pw.EdgeInsets.only(right: 12),
                          child: pw.Image(logoImage),
                        ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('REPORTE DIARIO DE VENTAS', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                          pw.Text('RESTAURANTE KIMSA', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                          pw.Text('RUC: 10428050938', style: const pw.TextStyle(fontSize: 8)),
                          pw.Text('PROL. LIBERTAD N° 965-969', style: const pw.TextStyle(fontSize: 8)),
                        ],
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('FECHA: $dateStr', style: const pw.TextStyle(fontSize: 8)),
                      pw.Text('HORA: $timeStr', style: const pw.TextStyle(fontSize: 8)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),
            
            // --- RESUMEN FINANCIERO ---
            pw.Text('RESUMEN DE CAJA', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13)),
            pw.Divider(thickness: 1),
            pw.SizedBox(height: 6),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('VENTAS EN EFECTIVO:', style: const pw.TextStyle(fontSize: 10)),
                pw.Text('S/ ${cash.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              ],
            ),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('VENTAS CON TARJETA:', style: const pw.TextStyle(fontSize: 10)),
                pw.Text('S/ ${card.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              ],
            ),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('VENTAS DIGITALES (YAPE/OTROS):', style: const pw.TextStyle(fontSize: 10)),
                pw.Text('S/ ${digital.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              ],
            ),
            pw.Divider(thickness: 0.5),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL RECAUDADO:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                pw.Text('S/ ${total.toStringAsFixed(2)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14, color: PdfColors.green)),
              ],
            ),
            pw.SizedBox(height: 15),

            // --- TOP PRODUCTOS ---
            pw.Text('TOP 10 PRODUCTOS MÁS VENDIDOS', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
            pw.SizedBox(height: 6),
            pw.Table.fromTextArray(
              headers: ['POS', 'PRODUCTO', 'CANTIDAD'],
              data: List.generate(topProducts.length, (index) {
                final entry = topProducts[index];
                return [
                  '${index + 1}',
                  entry.key,
                  '${entry.value}',
                ];
              }),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellPadding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 4),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            ),
            pw.SizedBox(height: 15),

            // --- DETALLE DE TRANSACCIONES ---
            pw.Text('DETALLE DE TRANSACCIONES', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
            pw.SizedBox(height: 6),
            pw.Table.fromTextArray(
              headers: ['HORA', 'DOC', 'DESCRIPCIÓN', 'MÉTODO', 'TOTAL'],
              data: orders.map((o) {
                final time = o.paidAt != null ? DateFormat('HH:mm').format(o.paidAt!) : '--:--';
                final desc = o.isDelivery ? (o.customerName ?? 'LLEVAR') : 'MESA ${o.tableNumber}';
                return [
                  time,
                  o.documentNumber ?? '---',
                  desc,
                  o.paymentMethod?.toUpperCase() ?? '---',
                  'S/ ${o.total.toStringAsFixed(2)}'
                ];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellPadding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 4),
              cellAlignment: pw.Alignment.centerLeft,
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            ),
            
            pw.SizedBox(height: 20),
            pw.Center(child: pw.Text('*** FIN DEL REPORTE ***', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey))),
          ];
        },
      ),
    );

    try {
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => doc.save(),
        name: 'Reporte_Ventas_$dateStr',
      );
    } catch (e) {
      debugPrint('❌ Error al exportar reporte: $e');
    }
  }

  /// Función auxiliar para simular el envío de comandos a la impresora
  static void _printLine(String text, {String align = 'left', bool bold = false, String size = 'normal'}) {
    print('\x1B[32m[TICKET]\x1B[0m $text');
  }
}
