import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kimsa/providers/config_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/core/app_colors.dart';
import 'package:kimsa/data/models/order_model.dart';
import 'package:kimsa/data/models/product_model.dart';
import 'package:kimsa/services/printing_service.dart';

class SettingsView extends StatefulWidget {
  final bool isMobile;
  const SettingsView({super.key, required this.isMobile});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {

  bool _obscureToken = true;

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    final provider = context.watch<ConfigProvider>();
    final config = provider.config;

    if (provider.isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.green));
    }

    final nameCtrl = TextEditingController(text: config['businessName'] ?? '');
    final addrCtrl = TextEditingController(text: config['address'] ?? '');
    final phoneCtrl = TextEditingController(text: config['phone'] ?? '');
    final curCtrl = TextEditingController(text: config['currency'] ?? 'S/');
    // final pinCtrl = TextEditingController(text: config['cancelPin'] ?? '1234');

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.all(widget.isMobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Configuración General', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: textColor, letterSpacing: -1)),
          const SizedBox(height: 8),
          Text('Administra la identidad de tu marca y la configuración del sistema.', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 48),
          
          _buildSectionHeader('Información del Negocio', Icons.business_rounded, textColor),
          const SizedBox(height: 24),
          
          Container(
            constraints: const BoxConstraints(maxWidth: 800),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 30, offset: const Offset(0, 15))
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      _buildSettingsField('Nombre del Negocio', nameCtrl, Icons.restaurant_rounded, isDark, textColor),
                      const SizedBox(height: 32),
                      _buildSettingsField('Dirección Física', addrCtrl, Icons.location_on_rounded, isDark, textColor),
                      const SizedBox(height: 32),
                      if (widget.isMobile)
                        Column(
                          children: [
                            _buildSettingsField('Teléfono de Contacto', phoneCtrl, Icons.phone_rounded, isDark, textColor),
                            const SizedBox(height: 32),
                            _buildSettingsField('Moneda (Símbolo)', curCtrl, Icons.monetization_on_rounded, isDark, textColor),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(child: _buildSettingsField('Teléfono de Contacto', phoneCtrl, Icons.phone_rounded, isDark, textColor)),
                            const SizedBox(width: 32),
                            Expanded(child: _buildSettingsField('Moneda (Símbolo)', curCtrl, Icons.monetization_on_rounded, isDark, textColor)),
                          ],
                        ),
                      const SizedBox(height: 48),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (nameCtrl.text.trim().isEmpty) return;
                            try {
                              await provider.updateConfig({
                                'businessName': nameCtrl.text.trim(),
                                'address': addrCtrl.text.trim(),
                                'phone': phoneCtrl.text.trim(),
                                'currency': curCtrl.text.trim(),
                              });
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                                  content: Text('Configuración guardada exitosamente'),
                                  backgroundColor: AppColors.green,
                                  behavior: SnackBarBehavior.floating,
                                ));
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: AppColors.red,
                                  behavior: SnackBarBehavior.floating,
                                ));
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 22),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                            shadowColor: AppColors.green.withOpacity(0.4),
                          ),
                          child: const Text('Guardar Cambios', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.5)),
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 64),
          
          _buildSectionHeader('Integración SUNAT', Icons.account_balance_rounded, textColor),
          const SizedBox(height: 12),
          Text('Configura la emisión de documentos electrónicos legales (SUNAT).', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 24),
          _buildInvoicingSection(provider, config, isDark, textColor, cardColor, borderColor),
          const SizedBox(height: 64),
          
          _buildSectionHeader('Pruebas de Hardware', Icons.print_rounded, textColor),
          const SizedBox(height: 8),
          Text('Verifica la conexión con tus tiqueteras térmicas y periféricos.', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 24),
          
          if (widget.isMobile)
            Column(
              children: [
                _buildTestPrintCard(context, '1', isDark, textColor, cardColor, borderColor),
                const SizedBox(height: 16),
                _buildTestPrintCard(context, '2', isDark, textColor, cardColor, borderColor),
                const SizedBox(height: 16),
                _buildTestReceiptCard(context, isDark, textColor, cardColor, borderColor),
              ],
            )
          else
            Wrap(
              spacing: 24,
              runSpacing: 24,
              children: [
                SizedBox(width: 300, child: _buildTestPrintCard(context, '1', isDark, textColor, cardColor, borderColor)),
                SizedBox(width: 300, child: _buildTestPrintCard(context, '2', isDark, textColor, cardColor, borderColor)),
                SizedBox(width: 300, child: _buildTestReceiptCard(context, isDark, textColor, cardColor, borderColor)),
              ],
            ),
          
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color textColor) => Row(
    children: [
      Icon(icon, color: AppColors.green, size: 24),
      const SizedBox(width: 12),
      Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: textColor, letterSpacing: -0.5)),
    ],
  );

  Widget _buildTestPrintCard(BuildContext context, String station, bool isDark, Color textColor, Color cardColor, Color borderColor) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.print_rounded, color: AppColors.green, size: 20),
              ),
              const SizedBox(width: 16),
              Text('COCINA $station', style: TextStyle(fontWeight: FontWeight.w900, color: textColor, fontSize: 16, letterSpacing: 0.5)),
            ],
          ),
          const SizedBox(height: 16),
          Text('Impresora del sistema:', style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.4), fontWeight: FontWeight.w900, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text('"Cocina $station"', style: TextStyle(fontSize: 13, color: textColor.withOpacity(0.7), fontWeight: FontWeight.w600, fontStyle: FontStyle.italic)),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _testPrinter(station),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                foregroundColor: textColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: borderColor)),
              ),
              child: const Text('IMPRIMIR PRUEBA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildTestReceiptCard(BuildContext context, bool isDark, Color textColor, Color cardColor, Color borderColor) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.receipt_long_rounded, color: Colors.blue, size: 20),
              ),
              const SizedBox(width: 16),
              Text('BOLETA / CAJA', style: TextStyle(fontWeight: FontWeight.w900, color: textColor, fontSize: 16, letterSpacing: 0.5)),
            ],
          ),
          const SizedBox(height: 16),
          Text('Impresora del sistema:', style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.4), fontWeight: FontWeight.w900, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text('"Caja"', style: TextStyle(fontSize: 13, color: textColor.withOpacity(0.7), fontWeight: FontWeight.w600, fontStyle: FontStyle.italic)),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _testReceipt(),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                foregroundColor: textColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: borderColor)),
              ),
              child: const Text('IMPRIMIR PRUEBA', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1)),
            ),
          ),
        ],
      ),
    );
  }


  void _testPrinter(String station) async {
    final testOrder = OrderModel(
      id: 'TEST-${DateTime.now().millisecond}',
      tableId: '0',
      tableNumber: 'TEST',
      waiterId: 'admin',
      waiterName: 'ADMINISTRADOR',
      status: 'ready',
      items: [
        ProductModel(
          id: 'test_item',
          name: 'TICKET DE PRUEBA - COCINA $station',
          description: '',
          categoryId: '',
          price: 0.0,
          station: station,
        ).toOrderItem(1),
      ],
      subtotal: 0.0,
      total: 0.0,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Enviando prueba a Cocina $station...'),
        backgroundColor: AppColors.headerDark,
        duration: const Duration(seconds: 2),
      )
    );

    await PrintingService.printKitchenTicket(testOrder);
  }

  void _testReceipt() async {
    final testOrder = OrderModel(
      id: 'TEST-BOLETA',
      tableId: '0',
      tableNumber: '10',
      waiterId: 'admin',
      waiterName: 'ADMINISTRADOR',
      status: 'paid',
      documentType: 'Boleta',
      documentNumber: 'B001-0000001',
      customerName: 'CLIENTE DE PRUEBA',
      customerDocument: '12345678',
      paymentMethod: 'Efectivo',
      items: [
        ProductModel(
          id: 'test_p1',
          name: 'PRODUCTO DE PRUEBA A',
          categoryId: '',
          price: 25.50,
        ).toOrderItem(2),
        ProductModel(
          id: 'test_p2',
          name: 'PRODUCTO DE PRUEBA B',
          categoryId: '',
          price: 15.00,
        ).toOrderItem(1),
      ],
      subtotal: 66.00,
      total: 66.00,
      paidAt: DateTime.now(),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Enviando prueba de Boleta...'),
        backgroundColor: AppColors.green,
        duration: Duration(seconds: 2),
      )
    );

    await PrintingService.printReceipt(testOrder, config: context.read<ConfigProvider>().config);
  }


  Widget _buildSettingsField(
      String label, TextEditingController controller, IconData icon, bool isDark, Color textColor, {bool isPassword = false, Widget? suffixIcon}) {
    final fieldColor = isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF9FAFB);
    final borderColor = isDark ? Colors.white.withOpacity(0.1) : AppColors.lightGrey;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: textColor,
                fontSize: 14)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: isPassword,
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            prefixIcon: Container(
              margin: const EdgeInsets.only(right: 12, left: 12),
              child: Icon(icon, color: AppColors.green, size: 20),
            ),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: fieldColor,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.green, width: 2)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          ),
        ),
      ],
    );
  }
  Widget _buildInvoicingSection(ConfigProvider provider, Map<String, dynamic> config, bool isDark, Color textColor, Color cardColor, Color borderColor) {
    final bool isEnabled = config['enableInvoicing'] ?? false;
    final urlCtrl = TextEditingController(text: config['invoicingApiUrl'] ?? '');
    final tokenCtrl = TextEditingController(text: config['invoicingToken'] ?? '');

    return Container(
      constraints: const BoxConstraints(maxWidth: 800),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Facturación Electrónica', style: TextStyle(fontWeight: FontWeight.w900, color: textColor, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text('Habilitar emisión de Boletas y Facturas vía API de Terceros.', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 11)),
                  ],
                ),
              ),
              Switch(
                value: isEnabled,
                onChanged: (val) {
                  provider.updateConfig({'enableInvoicing': val});
                },
                activeColor: AppColors.green,
              ),
            ],
          ),
          if (isEnabled) ...[
            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 32),
            _buildSettingsField('URL del API Facturador (PSE)', urlCtrl, Icons.link_rounded, isDark, textColor),
            const SizedBox(height: 24),
            _buildSettingsField(
              'Token de Autorización', 
              tokenCtrl, 
              Icons.key_rounded, 
              isDark, 
              textColor, 
              isPassword: _obscureToken,
              suffixIcon: IconButton(
                icon: Icon(_obscureToken ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: AppColors.green.withOpacity(0.5)),
                onPressed: () => setState(() => _obscureToken = !_obscureToken),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => provider.updateConfig({
                  'invoicingApiUrl': urlCtrl.text.trim(),
                  'invoicingToken': tokenCtrl.text.trim(),
                }).then((_) => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Credenciales de Facturación guardadas')))),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: const Text('GUARDAR CREDENCIALES', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
