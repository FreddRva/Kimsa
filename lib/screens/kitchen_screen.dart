import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';
import 'dart:ui';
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

class _KitchenScreenState extends State<KitchenScreen> with TickerProviderStateMixin {
  OrderProvider? _orderProvider;
  final Set<String> _lastPendingIds = {};  
  final Set<String> _lastCancelledIds = {}; 
  String _selectedStation = 'Todas'; 
  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
    _loadStation();
  }

  void _loadStation() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('kitchen_selected_station') ?? 'Todas';
    if (mounted) {
      setState(() {
        _selectedStation = saved;
      });
    }
  }

  void _saveStation(String station) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kitchen_selected_station', station);
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final newProvider = Provider.of<OrderProvider>(context, listen: true);
    _orderProvider = newProvider;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkNewOrders();
    });
  }

  void _checkNewOrders() {
    if (!mounted || _orderProvider == null) return;
    var pendingOrders = _orderProvider!.activeOrders.where((o) => o.status == 'pending').toList();
    if (_selectedStation != 'Todas') {
      pendingOrders = pendingOrders.where((o) => o.items.any((i) => i.station == _selectedStation)).toList();
    }
    final pendingIds = pendingOrders.map((o) => o.id).toSet();
    final newlyDetected = pendingIds.difference(_lastPendingIds);
    for (final id in newlyDetected) {
      final order = pendingOrders.firstWhere((o) => o.id == id);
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
    _lastPendingIds.addAll(pendingIds);
    var cancelledOrders = _orderProvider!.cancelledOrders
        .where((o) => o.cancelledFromStatus == 'preparing' || o.cancelledFromStatus == 'ready')
        .toList();
    if (_selectedStation != 'Todas') {
      cancelledOrders = cancelledOrders.where((o) => o.items.any((i) => i.station == _selectedStation)).toList();
    }
    final cancelledIds = cancelledOrders.map((o) => o.id).toSet();
    final newlyCancelled = cancelledIds.difference(_lastCancelledIds);
    if (newlyCancelled.isNotEmpty) {
      AudioService.orderCancelled();
    }
    _lastCancelledIds.addAll(cancelledIds);
  }

  void _handleAdvance(OrderModel order) {
    context.read<OrderProvider>().advanceOrderStatus(order.id);
  }

  void _handleDelete(OrderModel order) {
    // En el KDS, usualmente Advance mueve a 'ready' o 'delivered'
    // Si queremos "anular" o "terminar", usamos la lógica del provider
    context.read<OrderProvider>().advanceOrderStatus(order.id);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderProvider>();
    List<OrderModel> orders = provider.activeOrders.where((o) => o.status != 'delivered').toList();
    
    if (_selectedStation != 'Todas') {
      orders = orders.where((order) => order.items.any((item) => item.station == _selectedStation)).toList();
    }

    final size = MediaQuery.sizeOf(context);
    final bool isMobile = size.width < 600;
    final bool isTablet = size.width >= 600 && size.width <= 1000;
    final crossAxisCount = size.width > 1400 ? 4 : (size.width > 1000 ? 3 : (size.width > 600 ? 2 : 1));
    final double aspectRatio = isMobile ? 1.1 : (isTablet ? 0.95 : 0.82);
    final isDark = context.watch<ThemeProvider>().isDarkMode('kitchen');

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020202) : const Color(0xFFF8F9FA),
      body: Stack(
        children: [
          if (isDark) _buildAnimatedBackground(),
          SafeArea(
            child: Column(
              children: [
                _KitchenHeader(
                  pendingCount: orders.length, 
                  isMobile: isMobile,
                  selectedStation: _selectedStation,
                  onStationChanged: (val) {
                    setState(() => _selectedStation = val);
                    _saveStation(val);
                  },
                ),
                Expanded(
                  child: orders.isEmpty 
                    ? _buildEmptyState(isMobile) 
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        child: GridView.builder(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            childAspectRatio: aspectRatio,
                            mainAxisSpacing: 32,
                            crossAxisSpacing: 24,
                          ),
                          itemCount: orders.length,
                          itemBuilder: (context, index) {
                            return _KitchenOrderCard(
                              order: orders[index],
                              isMobile: isMobile,
                              stationFilter: _selectedStation,
                              onAdvance: () => _handleAdvance(orders[index]),
                              onDelete: () => _handleDelete(orders[index]),
                            );
                          },
                        ),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isMobile) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant_menu_rounded, size: isMobile ? 60 : 80,
              color: Colors.white.withOpacity(0.05)),
          const SizedBox(height: 16),
          Text(
            _selectedStation == 'Todas' ? 'COCINA DESPEJADA' : 'ESTACIÓN DESPEJADA',
            style: TextStyle(
              fontSize: isMobile ? 18 : 24,
              fontWeight: FontWeight.w900,
              color: Colors.white24,
              letterSpacing: isMobile ? 2 : 4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No hay pedidos pendientes para esta sección.',
            style: TextStyle(
              fontSize: isMobile ? 12 : 14,
              color: Colors.white.withOpacity(0.1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Stack(
          children: [
            Positioned(
              top: -150 + (100 * _bgController.value),
              left: -100 + (200 * (1 - _bgController.value)),
              child: _buildBlurCircle(500, AppColors.red.withOpacity(0.1)),
            ),
            Positioned(
              bottom: -200 + (150 * (1 - _bgController.value)),
              right: -150 + (250 * _bgController.value),
              child: _buildBlurCircle(600, Colors.indigo.withOpacity(0.08)),
            ),
            Container(color: Colors.black.withOpacity(0.7)),
          ],
        );
      },
    );
  }


  Widget _buildBlurCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color, blurRadius: 150, spreadRadius: 50),
        ],
      ),
    );
  }
}

class _KitchenHeader extends StatelessWidget {
  final int pendingCount;
  final bool isMobile;
  final String selectedStation;
  final Function(String) onStationChanged;

  const _KitchenHeader({
    required this.pendingCount,
    required this.isMobile,
    required this.selectedStation,
    required this.onStationChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('kitchen');
    final bgColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey;

    return Container(
      height: isMobile ? 140 : 180,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 40, vertical: 24),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(bottom: BorderSide(color: borderColor)),
        boxShadow: !isDark ? [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)] : [],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              // Logo
              Container(
                width: isMobile ? 40 : 64,
                height: isMobile ? 40 : 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [AppColors.red, Color(0xFF8B0000)]),
                  borderRadius: BorderRadius.circular(isMobile ? 12 : 20),
                  boxShadow: [BoxShadow(color: AppColors.red.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
                ),
                child: Icon(Icons.soup_kitchen_rounded, color: Colors.white, size: isMobile ? 18 : 24),
              ),
              const SizedBox(width: 16),
              // Branding
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KIMSA',
                      style: TextStyle(
                          color: isDark ? Colors.white : AppColors.red,
                          fontSize: isMobile ? 22 : 36,
                          fontWeight: FontWeight.w900,
                          letterSpacing: isMobile ? 4 : 12),
                    ),
                    Text(
                      'KDS PREMIUM SYSTEM',
                      style: TextStyle(
                          color: isDark ? Colors.white.withOpacity(0.3) : AppColors.grey,
                          fontSize: isMobile ? 8 : 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2),
                    ),
                  ],
                ),
              ),
              if (!isMobile) ...[
                _buildStationSelector(context),
                const SizedBox(width: 32),
              ],
              _buildStatChip(context, pendingCount, isMobile),
              if (!isMobile) ...[
                const SizedBox(width: 32),
                _buildThemeToggle(context, isMobile),
                const SizedBox(width: 16),
                _buildLogoutButton(context, isMobile),
                const SizedBox(width: 32),
                _buildTimeModule(context, isMobile),
              ],
            ],
          ),
          if (isMobile) ...[
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildThemeToggle(context, true),
                _buildTimeModule(context, true),
                _buildLogoutButton(context, true),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStationSelector(BuildContext context) {
    return Row(
      children: [
        _buildStationPillHeader(context, 'Todas'),
        const SizedBox(width: 12),
        _buildStationPillHeader(context, '1'),
        const SizedBox(width: 12),
        _buildStationPillHeader(context, '2'),
      ],
    );
  }

  Widget _buildStationPillHeader(BuildContext context, String value) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('kitchen');
    final isSelected = selectedStation == value;
    return GestureDetector(
      onTap: () => onStationChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.red.withOpacity(0.15) : (isDark ? Colors.transparent : Colors.black.withOpacity(0.02)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.red : (isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Text(
          value == 'Todas' ? 'TODAS' : 'COCINA $value',
          style: TextStyle(
            color: isSelected ? (isDark ? Colors.white : AppColors.red) : (isDark ? Colors.white.withOpacity(0.3) : AppColors.grey),
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildStatChip(BuildContext context, int count, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('kitchen');
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.03) : AppColors.red.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.red.withOpacity(0.1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$count', style: TextStyle(color: AppColors.red, fontSize: isMobile ? 18 : 24, fontWeight: FontWeight.w900)),
          Text('PEDIDOS', style: TextStyle(color: isDark ? Colors.white.withOpacity(0.2) : AppColors.red.withOpacity(0.4), fontSize: 8, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _buildTimeModule(BuildContext context, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('kitchen');
    return StreamBuilder<DateTime>(
      stream: Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
      builder: (context, snapshot) {
        final now = snapshot.data ?? DateTime.now();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(DateFormat('HH:mm:ss').format(now), style: TextStyle(color: isDark ? Colors.white : AppColors.headerDark, fontSize: isMobile ? 14 : 20, fontWeight: FontWeight.w900, letterSpacing: 1)),
            Text(DateFormat('EEEE, d MMMM').format(now).toUpperCase(), style: TextStyle(color: isDark ? Colors.white.withOpacity(0.2) : AppColors.grey, fontSize: 8, fontWeight: FontWeight.bold)),
          ],
        );
      }
    );
  }

  Widget _buildThemeToggle(BuildContext context, bool isMobile) {
    final themeProv = context.watch<ThemeProvider>();
    final isDark = themeProv.isDarkMode('kitchen');
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => themeProv.toggleTheme('kitchen', !isDark),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withOpacity(0.05) : AppColors.red.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : AppColors.red.withOpacity(0.1)),
          ),
          child: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            color: isDark ? Colors.amber : AppColors.red,
            size: isMobile ? 18 : 22,
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('kitchen');
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          await context.read<AuthProvider>().logout();
          if (context.mounted) {
            Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.red,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: AppColors.red.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))
            ],
          ),
          child: Icon(
            Icons.logout_rounded,
            color: Colors.white,
            size: isMobile ? 18 : 22,
          ),
        ),
      ),
    );
  }
}

class _KitchenOrderCard extends StatefulWidget {
  final OrderModel order;
  final bool isMobile;
  final String stationFilter;
  final VoidCallback onAdvance;
  final VoidCallback onDelete;

  const _KitchenOrderCard({
    required this.order,
    required this.isMobile,
    required this.stationFilter,
    required this.onAdvance,
    required this.onDelete,
  });

  @override
  State<_KitchenOrderCard> createState() => _KitchenOrderCardState();
}

class _KitchenOrderCardState extends State<_KitchenOrderCard> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('kitchen');
    final minutes = DateTime.now().difference(widget.order.createdAt ?? DateTime.now()).inMinutes;
    final isUrgent = minutes >= 15;
    final cardBorder = isUrgent ? AppColors.red.withOpacity(0.5) : (isDark ? Colors.white.withOpacity(0.05) : AppColors.lightGrey);
    final cardBg = isDark ? const Color(0xFF0F0F0F) : Colors.white;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) => Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: isUrgent 
              ? AppColors.red.withOpacity(0.3 + (0.4 * _pulseController.value)) 
              : cardBorder, 
            width: isUrgent ? 2 : 1
          ),
          boxShadow: [
            if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, 8)),
            BoxShadow(
              color: isUrgent 
                ? AppColors.red.withOpacity(0.1 * _pulseController.value) 
                : Colors.black.withOpacity(isDark ? 0.3 : 0.0), 
              blurRadius: 30, 
              spreadRadius: isUrgent ? 5 : 0
            )
          ],
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.02) : Colors.black.withOpacity(0.01),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(31)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.order.isDelivery ? 'PARA LLEVAR' : 'MESA ${widget.order.tableNumber}',
                        style: TextStyle(color: isDark ? Colors.white : AppColors.headerDark, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${widget.order.id.substring(max(0, widget.order.id.length - 6)).toUpperCase()}',
                        style: TextStyle(color: isDark ? Colors.white.withOpacity(0.3) : AppColors.grey, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  if (isUrgent)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: AppColors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.red.withOpacity(0.3))),
                      child: const Text('URGENTE', style: TextStyle(color: AppColors.red, fontSize: 10, fontWeight: FontWeight.w900)),
                    ),
                ],
              ),
            ),
            
            // Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: widget.order.items.where((item) => widget.stationFilter == 'Todas' || item.station == widget.stationFilter).map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(color: AppColors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        alignment: Alignment.center,
                        child: Text('${item.quantity}', style: const TextStyle(color: AppColors.red, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.productName.toUpperCase(), style: TextStyle(color: isDark ? Colors.white : AppColors.headerDark, fontWeight: FontWeight.bold, fontSize: 13)),
                            if (item.notes != null && item.notes!.isNotEmpty)
                              Text('"${item.notes}"', style: const TextStyle(color: AppColors.yellowOrangeDark, fontSize: 11, fontStyle: FontStyle.italic)),
                          ],
                        ),
                      ),
                    ],
                  ),
                )).toList(),
              ),
            ),
            
            // Footer Action
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: widget.onAdvance,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.order.status == 'pending' ? AppColors.red : AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(
                    widget.order.status == 'pending' ? 'PREPARAR' : 'LISTO',
                    style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
