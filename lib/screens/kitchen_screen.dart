import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../providers/theme_provider.dart';
import '../data/models/order_model.dart';
import '../services/tts_service.dart';
import '../services/audio_service.dart';


/// Pantalla de Cocina (Kitchen Display System) - SaaS Premium
class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key});

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  OrderProvider? _orderProvider;
  final Set<String> _lastPendingIds = {};  // IDs de pedidos pendientes ya conocidos
  final Set<String> _lastCancelledIds = {}; // IDs de pedidos cancelados ya conocidos

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newProvider = Provider.of<OrderProvider>(context, listen: true);
    _orderProvider = newProvider;
    // Pequeño retardo para no interferir con la construcción inicial
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkNewOrders();
    });
  }

  void _checkNewOrders() {
    if (!mounted || _orderProvider == null) return;
    
    // --- Nuevos pedidos: detección por ID + filtro de edad ---
    // Filtramos SOLO los pedidos pendientes creados en los últimos 90 segundos.
    // Esto evita disparar sonido para pedidos viejos al reconectar/reabrir la app.
    final pendingOrders = _orderProvider!.activeOrders.where((o) => o.status == 'pending').toList();
    final pendingIds = pendingOrders.map((o) => o.id).toSet();

    final newlyDetected = pendingIds.difference(_lastPendingIds);
    for (final id in newlyDetected) {
      final order = pendingOrders.firstWhere((o) => o.id == id);
      // Solo suena si el pedido fue creado hace menos de 90 segundos
      final isRecent = order.createdAt != null &&
          DateTime.now().difference(order.createdAt!).inSeconds < 90;
      if (isRecent) {
        final displayName = order.isDelivery && order.customerName != null
            ? order.customerName!
            : 'mesa ${order.tableNumber}';
        AudioService.newOrder();
        Future.delayed(const Duration(milliseconds: 900), () {
          TtsService.speak('Pedido nuevo, $displayName');
        });
      }
    }
    _lastPendingIds
      ..clear()
      ..addAll(pendingIds);

    // --- Pedidos cancelados: usa cancelledOrders (el stream correcto para status=cancelled) ---
    // Solo nos interesan los que la cocina ya había trabajado (preparing o ready)
    final cancelledIds = _orderProvider!.cancelledOrders
        .where((o) =>
               o.cancelledFromStatus == 'preparing' || o.cancelledFromStatus == 'ready')
        .map((o) => o.id)
        .toSet();

    final newlyCancelled = cancelledIds.difference(_lastCancelledIds);
    if (newlyCancelled.isNotEmpty) {
      AudioService.orderCancelled();
    }
    _lastCancelledIds
      ..clear()
      ..addAll(cancelledIds);
  }


  void _advanceOrderStatus(String orderId) {
    context.read<OrderProvider>().advanceOrderStatus(orderId);
    // Mostrar feedback opcional
    final activeOrders = context.read<OrderProvider>().activeOrders;
    if (activeOrders.indexWhere((o) => o.id == orderId) == -1) {
      // Significa que fue entregado y se removió de la lista activa
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Text('Pedido entregado al mozo.'),
            ],
          ),
          backgroundColor: AppColors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(20),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    // Filtrar los pedidos que ya fueron entregados al mozo
    // Pero incluir anulados para que el cocinero los vea y los borre manualmente
    final orders = provider.activeOrders.where((o) => o.status != 'delivered').toList();
    final size = MediaQuery.sizeOf(context);
    final bool isMobile = size.width < 600;
    final bool isTablet = size.width >= 600 && size.width <= 1000;
    
    final crossAxisCount = size.width > 1400 ? 4 : (size.width > 1000 ? 3 : (size.width > 600 ? 2 : 1));
    final double aspectRatio = isMobile ? 1.1 : (isTablet ? 0.95 : 0.82);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor, // Soporte para temas
      body: SafeArea(
        child: Column(
          children: [
            _KitchenHeader(pendingCount: orders.length, isMobile: isMobile),
            Expanded(
              child: orders.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.restaurant_menu_rounded, size: isMobile ? 60 : 80,
                              color: Theme.of(context).iconTheme.color?.withOpacity(0.12) ?? Colors.white.withOpacity(0.05)),
                          const SizedBox(height: 16),
                          Text(
                            'COCINA DESPEJADA',
                            style: TextStyle(
                              fontSize: isMobile ? 18 : 24,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.25) ?? Colors.white24,
                              letterSpacing: isMobile ? 2 : 4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Todos los pedidos han sido atendidos.',
                            style: TextStyle(
                              fontSize: isMobile ? 12 : 14,
                              color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.35) ?? Colors.white.withOpacity(0.1),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Padding(
                      padding: EdgeInsets.all(isMobile ? 16 : 32),
                      child: isMobile
                          ? ListView.separated(
                              itemCount: orders.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 16),
                              itemBuilder: (context, index) {
                                final order = orders[index];
                                return _KitchenOrderCard(
                                  order: order,
                                  isMobile: true,
                                  onAdvance: () => _advanceOrderStatus(order.id),
                                  onDelete: () => context.read<OrderProvider>().advanceOrderStatus(order.id),
                                );
                              },
                            )
                          : GridView.builder(
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: 32,
                                mainAxisSpacing: 32,
                                childAspectRatio: aspectRatio,
                              ),
                              itemCount: orders.length,
                              itemBuilder: (context, index) {
                                final order = orders[index];
                                return _KitchenOrderCard(
                                  order: order,
                                  isMobile: false,
                                  onAdvance: () => _advanceOrderStatus(order.id),
                                  onDelete: () => context.read<OrderProvider>().advanceOrderStatus(order.id),
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KitchenHeader extends StatelessWidget {
  final int pendingCount;
  final bool isMobile;
  const _KitchenHeader({required this.pendingCount, required this.isMobile});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: isMobile ? 70 : 90,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 40),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.05), width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? 8 : 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.red, Color(0xFF8B0000)]),
              borderRadius: BorderRadius.circular(isMobile ? 10 : 14),
              boxShadow: [BoxShadow(color: AppColors.red.withOpacity(0.2), blurRadius: 15)],
            ),
            child: Icon(Icons.soup_kitchen_rounded, color: Colors.white, size: isMobile ? 20 : 24),
          ),
          SizedBox(width: isMobile ? 12 : 24),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'KIMSA',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: isMobile ? 18 : 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: isMobile ? 2 : 4),
                ),
                if (!isMobile)
                  Text(
                    'KITCHEN DISPLAY SYSTEM',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.3),
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          
          Row(
            children: [
              _buildStatChip(pendingCount, isMobile),
              SizedBox(width: isMobile ? 12 : 40),
              _buildTimeModule(isMobile),
              SizedBox(width: isMobile ? 8 : 32),
              IconButton(
                icon: Icon(Icons.logout_rounded, color: Colors.white.withOpacity(0.2), size: 20),
                onPressed: () async {
                  await context.read<AuthProvider>().logout();
                  if (context.mounted) {
                    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
                  }
                },
              ),
              const SizedBox(width: 16),
              Consumer<ThemeProvider>(
                builder: (context, themeProv, _) => IconButton(
                  icon: Icon(
                    themeProv.isDarkMode('kitchen') ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: themeProv.isDarkMode('kitchen') ? Colors.indigoAccent : Colors.orange,
                    size: 20,
                  ),
                  onPressed: () => themeProv.toggleTheme('kitchen', !themeProv.isDarkMode('kitchen')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(int count, bool isMobile) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 20, vertical: isMobile ? 6 : 10),
      decoration: BoxDecoration(
        color: count > 0 ? AppColors.red.withOpacity(0.1) : Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: count > 0 ? AppColors.red.withOpacity(0.3) : Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: count > 0 ? AppColors.red : Colors.grey, shape: BoxShape.circle)),
          SizedBox(width: isMobile ? 8 : 12),
          Text(
            isMobile ? '$count ACT' : '$count PEDIDOS ACTIVOS',
            style: TextStyle(color: count > 0 ? AppColors.red : Colors.white24, fontSize: isMobile ? 9 : 11, fontWeight: FontWeight.w900, letterSpacing: 1),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeModule(bool isMobile) {
    return Row(
      children: [
        Icon(Icons.schedule_rounded, color: Colors.white24, size: isMobile ? 14 : 18),
        SizedBox(width: isMobile ? 8 : 12),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMobile)
              const Text(
                'PRODUCCIÓN EN VIVO',
                style: TextStyle(color: Colors.white24, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1),
              ),
            Text(
              DateTime.now().hour.toString().padLeft(2, '0') + ':' + DateTime.now().minute.toString().padLeft(2, '0'),
              style: TextStyle(color: Colors.white, fontSize: isMobile ? 14 : 18, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ],
    );
  }
}

class _KitchenOrderCard extends StatelessWidget {
  const _KitchenOrderCard({required this.order, required this.onAdvance, required this.onDelete, required this.isMobile});

  final OrderModel order;
  final VoidCallback onAdvance;
  final VoidCallback onDelete;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    Color accentColor;
    String statusLabel;
    
    switch (order.status) {
      case 'preparing':
        accentColor = Colors.orange;
        statusLabel = 'EN PREPARACIÓN';
        break;
      case 'ready':
        accentColor = AppColors.green;
        statusLabel = 'PEDIDO LISTO';
        break;
      case 'waiting_payment':
        accentColor = Colors.tealAccent;
        statusLabel = 'ENVIADO A CAJA 💳';
        break;
      case 'cancelled':
        accentColor = AppColors.red;
        statusLabel = 'PEDIDO ANULADO';
        break;
      default:
        accentColor = AppColors.red;
        statusLabel = 'NUEVO PEDIDO';
    }

    final isUrgent = order.createdAt != null && DateTime.now().difference(order.createdAt!).inMinutes > 15;
    final timeStr = order.createdAt != null ? '${DateTime.now().difference(order.createdAt!).inMinutes}m' : '--';

    return GestureDetector(
      onTap: order.status == 'cancelled' ? onDelete : null,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: order.status == 'cancelled' ? Colors.grey.withOpacity(0.1) : const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: order.status == 'cancelled' ? Colors.white24 : (isUrgent ? AppColors.red.withOpacity(0.5) : Colors.white.withOpacity(0.05)), 
                width: (isUrgent || order.status == 'cancelled') ? 2 : 1
              ),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 10))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Elegant Header
                Padding(
                  padding: EdgeInsets.all(isMobile ? 16 : 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              if (order.isDelivery) ...[Icon(Icons.shopping_bag_outlined, color: Colors.orange.withOpacity(order.status == 'cancelled' ? 0.4 : 1), size: 14), const SizedBox(width: 6)],
                              Text(
                                order.isDelivery
                                    ? (order.customerName ?? 'Para Llevar').toUpperCase()
                                    : 'MESA ${order.tableNumber}',
                                style: TextStyle(color: order.status == 'cancelled' ? Colors.white38 : Colors.white, fontSize: isMobile ? 16 : 18, fontWeight: FontWeight.w900),
                              ),
                            ]),
                            const SizedBox(height: 4),
                            Text(statusLabel, style: TextStyle(color: order.status == 'cancelled' ? Colors.white24 : accentColor, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                          ],
                        ),
                      if (order.status != 'cancelled')
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: isUrgent ? AppColors.red.withOpacity(0.2) : Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
                          child: Row(
                            children: [
                              Icon(Icons.timer_rounded, size: 12, color: isUrgent ? AppColors.red : Colors.white38),
                              const SizedBox(width: 4),
                              Text(timeStr, style: TextStyle(color: isUrgent ? AppColors.red : Colors.white38, fontSize: 10, fontWeight: FontWeight.w900)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                
                const Divider(height: 1, color: Colors.white10),
                
                // Items List
                Padding(
                  padding: EdgeInsets.all(isMobile ? 16 : 24),
                  child: Column(
                    children: order.items.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;
                      return Padding(
                        padding: EdgeInsets.only(bottom: index == order.items.length - 1 ? 0 : 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${item.quantity}x', style: TextStyle(color: order.status == 'cancelled' ? Colors.white24 : accentColor, fontWeight: FontWeight.w900, fontSize: 14)),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.productName.toUpperCase(), style: TextStyle(color: order.status == 'cancelled' ? Colors.white38 : Colors.white, fontSize: 14, fontWeight: FontWeight.w800, height: 1.2)),
                                  if (item.notes != null && item.notes!.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text('Nota: ${item.notes}', style: TextStyle(color: order.status == 'cancelled' ? Colors.white12 : Colors.orange, fontSize: 10, fontStyle: FontStyle.italic, fontWeight: FontWeight.bold)),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                
                // Final Action
                 if (order.status != 'cancelled' && order.status != 'waiting_payment')
                  Padding(
                    padding: EdgeInsets.all(isMobile ? 16 : 24),
                    child: SizedBox(
                      height: isMobile ? 45 : 60,
                      child: ElevatedButton(
                        onPressed: onAdvance,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: Text(
                          order.status == 'pending' ? 'PREPARAR' : (order.status == 'preparing' ? 'MARCAR LISTO' : 'LISTO'),
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: isMobile ? 11 : 13),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (order.status == 'cancelled')
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cancel_rounded, color: Colors.white, size: 48),
                      SizedBox(height: 12),
                      Text('PEDIDO ANULADO', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 2)),
                      SizedBox(height: 8),
                      Text('Toca para eliminar', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
