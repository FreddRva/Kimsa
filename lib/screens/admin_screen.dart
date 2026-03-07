import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../providers/auth_provider.dart';
import '../providers/product_provider.dart';
import '../providers/category_provider.dart';
import '../providers/order_provider.dart';
import '../providers/table_provider.dart';
import '../providers/user_provider.dart';
import '../providers/config_provider.dart';
import '../providers/theme_provider.dart';
import '../data/models/product_model.dart';
import '../data/models/category_model.dart';
import '../data/models/order_model.dart';
import '../data/models/table_model.dart';
import '../data/models/user_model.dart';
import '../core/app_colors.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/utils/image_utils.dart';

/// Pantalla de Administración (Dashboard & Configuración) - SaaS Premium
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _selectedIndex = 0;
  bool _obscurePin = true;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final bool isMobile = constraints.maxWidth < 1100;
      final bool isDark = context.watch<ThemeProvider>().isDarkMode('admin');
      final bgColor = isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF3F4F6);
      final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
      final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
      final textColor = isDark ? Colors.white : AppColors.headerDark;

      return Scaffold(
        key: _scaffoldKey,
        backgroundColor: bgColor,
        drawer: isMobile
            ? Drawer(
                child: _buildSidebar(isMobile: true),
              )
            : null,
        body: Row(
          children: [
            // Sidebar (Solo en Desktop)
            if (!isMobile) _buildSidebar(isMobile: false),

            // Área de Contenido Principal
            Expanded(
              child: SafeArea(
                child: Column(
                  children: [
                    _buildTopHeader(isMobile),
                    Expanded(
                      child: _buildMainContent(isMobile),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  // --- ELEMENTOS ESTRUCTURALES ---

  Widget _buildSidebar({required bool isMobile}) {
    return Container(
      width: isMobile ? double.infinity : 260,
      decoration: BoxDecoration(color: AppColors.headerDark, boxShadow: [
        if (!isMobile)
          const BoxShadow(
              color: Colors.black12, blurRadius: 10, offset: Offset(2, 0))
      ]),
      child: Column(
        children: [
          // Branding (En Drawer móvil puede ser diferente o igual)
          Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
                border: Border(
                    bottom: BorderSide(color: Colors.white.withOpacity(0.05)))),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.green,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.admin_panel_settings_rounded,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                const Text('KIMSA',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1)),
                if (isMobile) const Spacer(),
                if (isMobile)
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white54))
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Opciones de Navegación
          _buildNavItem(0, Icons.insert_chart_outlined_rounded, 'Overview', isMobile),
          _buildNavItem(1, Icons.restaurant_menu_rounded, 'Menú & Productos', isMobile),
          _buildNavItem(2, Icons.category_rounded, 'Categorías', isMobile),
          _buildNavItem(3, Icons.table_restaurant_rounded, 'Mesas', isMobile),
          _buildNavItem(4, Icons.people_alt_outlined, 'Equipo', isMobile),
          _buildNavItem(5, Icons.settings_outlined, 'Configuración', isMobile),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String title, bool isMobile) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
        if (isMobile) Navigator.pop(context);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        decoration: BoxDecoration(
          color:
              isSelected ? Colors.white.withOpacity(0.05) : Colors.transparent,
          border: Border(
              left: BorderSide(
                  color: isSelected ? AppColors.green : Colors.transparent,
                  width: 4)),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: isSelected ? AppColors.green : Colors.white70, size: 22),
            const SizedBox(width: 16),
            Text(title,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.white70,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 14,
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    return Container(
      height: 72,
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 32),
      decoration: BoxDecoration(
          color: isDark ? const Color(0xFF141414) : Colors.white,
          border: Border(bottom: BorderSide(color: isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey))),
      child: Row(
        children: [
          if (isMobile)
            IconButton(
              icon: Icon(Icons.menu_rounded, color: textColor),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(_getScreenTitle().toUpperCase(),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: textColor,
                    fontSize: isMobile ? 12 : 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: isMobile ? 1 : 2)),
          ),
          Row(
            children: [
              IconButton(
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  color: isDark ? Colors.orange : Colors.indigoAccent,
                ),
                onPressed: () => context.read<ThemeProvider>().toggleTheme('admin', !isDark),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(Icons.notifications_none_rounded,
                    color: textColor.withOpacity(0.4)),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: const Text('No hay notificaciones nuevas'),
                      backgroundColor: isDark ? const Color(0xFF1A1A1A) : AppColors.headerDark));
                },
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                offset: const Offset(0, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                onSelected: (value) async {
                  if (value == 'logout') {
                    await context.read<AuthProvider>().logout();
                    if (mounted) {
                      Navigator.of(context)
                          .pushNamedAndRemoveUntil('/login', (_) => false);
                    }
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(
                    value: 'profile',
                    child: Row(
                      children: [
                        Icon(Icons.person_outline, size: 18),
                        SizedBox(width: 10),
                        Text('Mi Perfil'),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout_rounded, color: AppColors.red, size: 18),
                        SizedBox(width: 10),
                        Text('Cerrar Sesión',
                            style: TextStyle(color: AppColors.red)),
                      ],
                    ),
                  ),
                ],
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.green,
                      child: Text('A',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14)),
                    ),
                    if (!isMobile) ...[
                      const SizedBox(width: 12),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Administrador',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: textColor)),
                          Text('Rol: Dueño',
                              style: TextStyle(
                                  color: AppColors.grey.withOpacity(0.8),
                                  fontSize: 11)),
                        ],
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded,
                          color: AppColors.grey, size: 18),
                    ],
                  ],
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  String _getScreenTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Dashboard General';
      case 1:
        return 'Gestor de Menú';
      case 2:
        return 'Gestor de Categorías';
      case 3:
        return 'Gestión de Mesas';
      case 4:
        return 'Gestión de Empleados';
      case 5:
        return 'Configuración de Sistema';
      default:
        return 'Dashboard';
    }
  }

  // --- VISTAS INTERNAS ---

  Widget _buildMainContent(bool isMobile) {
    // Aquí usamos un IndexedStack o un Switch para renderizar cada módulo
    switch (_selectedIndex) {
      case 0:
        return _buildDashboardView(isMobile);
      case 1:
        return _buildMenuView(isMobile);
      case 2:
        return _buildCategoryView(isMobile);
      case 3:
        return _buildTableView(isMobile);
      case 4:
        return _buildEmployeeView(isMobile);
      case 5:
        return _buildSettingsView(isMobile);
      default:
        return _buildDashboardView(isMobile);
    }
  }

  // Vista 1: Estadísticas (Overview)
  Widget _buildDashboardView(bool isMobile) {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, _) {
        final double revenue = orderProvider.todayRevenue;
        final int tickets = orderProvider.todayTicketsCount;
        final double avgTicket = orderProvider.todayAverageTicket;
        final int activeTables = orderProvider.activeOrders.length;
        final double lostRevenue = orderProvider.todayLostRevenue;
        final int cancelledCount = orderProvider.todayCancelledCount;

        return SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // KPIs
              if (isMobile)
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: isMobile ? 8 : 12,
                  mainAxisSpacing: isMobile ? 8 : 12,
                  childAspectRatio: isMobile ? 1.3 : 1.5,
                  children: [
                    _buildKpiCard('Ventas Hoy', 'S/ ${revenue.toStringAsFixed(2)}', 'En tiempo real', Icons.trending_up, true, isMobile),
                    _buildKpiCard('Tickets', '$tickets', 'Hoy', Icons.receipt_long, true, isMobile),
                    _buildKpiCard('Promedio', 'S/ ${avgTicket.toStringAsFixed(2)}', 'Hoy', Icons.analytics_outlined, avgTicket >= 0, isMobile),
                    _buildKpiCard('Mesas', '$activeTables', 'Pendientes', Icons.table_restaurant_rounded, true, isMobile),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(child: _buildKpiCard('Ventas Hoy', 'S/ ${revenue.toStringAsFixed(2)}', 'En tiempo real', Icons.trending_up, true, isMobile)),
                    const SizedBox(width: 24),
                    Expanded(child: _buildKpiCard('Tickets Pagados', '$tickets', 'Hoy', Icons.receipt_long, true, isMobile)),
                    const SizedBox(width: 24),
                    Expanded(child: _buildKpiCard('Ticket Promedio', 'S/ ${avgTicket.toStringAsFixed(2)}', 'Hoy', Icons.analytics_outlined, false, isMobile)),
                    const SizedBox(width: 24),
                    Expanded(child: _buildKpiCard('Mesas Activas', '$activeTables', 'Con pedido pendiente', Icons.table_restaurant_rounded, false, isMobile)),
                  ],
                ),

              const SizedBox(height: 32),

              // Módulos grandes simulados (Gráficos, Top Ventas)
              if (isMobile)
                Column(
                  children: [
                    _buildSalesChartSection(orderProvider, isMobile),
                    const SizedBox(height: 24),
                    _buildTopProductsSection(orderProvider, isMobile),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: _buildSalesChartSection(orderProvider, isMobile)),
                    const SizedBox(width: 24),
                    Expanded(flex: 1, child: _buildTopProductsSection(orderProvider, isMobile)),
                  ],
                ),

              const SizedBox(height: 32),

              // Recent Orders Table
              _buildRecentOrdersSection(orderProvider, isMobile),

              const SizedBox(height: 32),

              // Lost Sales KPI row
              if (isMobile)
                Column(children: [
                  _buildKpiCard('Perdido Hoy', 'S/ ${lostRevenue.toStringAsFixed(2)}', '$cancelledCount anulado(s)', Icons.money_off_rounded, false, isMobile),
                  const SizedBox(height: 8),
                ])
              else
                Row(children: [
                  Expanded(child: _buildKpiCard('Ventas Perdidas Hoy', 'S/ ${lostRevenue.toStringAsFixed(2)}', '$cancelledCount pedido(s) anulado(s)', Icons.money_off_rounded, false, isMobile)),
                  const SizedBox(width: 24),
                  Expanded(flex: 3, child: Container()),
                ]),

              const SizedBox(height: 24),

              // Cancelled Orders Table
              _buildCancelledOrdersSection(orderProvider, isMobile),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWeeklySalesChart(List<OrderModel> orders) {
    final now = DateTime.now();
    final weekDays =
        List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));
    final dailyRevenue = <int, double>{};

    for (var day in weekDays) {
      final revenue = orders.where((OrderModel o) {
        if (o.paidAt == null) return false;
        return o.paidAt!.year == day.year &&
            o.paidAt!.month == day.month &&
            o.paidAt!.day == day.day;
      }).fold(0.0, (sum, o) => sum + (o as OrderModel).total);
      dailyRevenue[day.weekday] = revenue;
    }

    double maxRevenue =
        dailyRevenue.values.fold(0.0, (max, v) => v > max ? v : max);
    if (maxRevenue == 0) maxRevenue = 100; // Base para el gráfico vacío

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxRevenue * 1.2,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                'S/ ${rod.toY.toStringAsFixed(2)}',
                const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const days = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
                final dayIndex = (value.toInt() - 1) % 7;
                return Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(days[dayIndex],
                      style: const TextStyle(
                          color: AppColors.grey,
                          fontWeight: FontWeight.bold,
                          fontSize: 12)),
                );
              },
            ),
          ),
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: weekDays.map((day) {
          final revenue = dailyRevenue[day.weekday] ?? 0.0;
          return BarChartGroupData(
            x: day.weekday,
            barRods: [
              BarChartRodData(
                toY: revenue,
                color: day.day == now.day
                    ? AppColors.green
                    : AppColors.green.withOpacity(0.3),
                width: 16,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCancelledOrdersSection(OrderProvider provider, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    // All cancelled orders sorted by most recent
    final cancelled = provider.cancelledOrders.take(20).toList();

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.red.withOpacity(0.4), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.cancel_outlined, color: AppColors.red, size: 20),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pedidos Anulados', style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w800)),
                    Text('${cancelled.length} pedido(s) en historial reciente', style: const TextStyle(color: AppColors.grey, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          if (cancelled.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: Text('✅ Sin anulaciones registradas', style: TextStyle(color: AppColors.grey))),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                horizontalMargin: 24,
                columnSpacing: isMobile ? 20 : 36,
                columns: [
                  DataColumn(label: Text('TICKET', style: TextStyle(fontWeight: FontWeight.w800, color: textColor))),
                  DataColumn(label: Text('MESA', style: TextStyle(fontWeight: FontWeight.w800, color: textColor))),
                  DataColumn(label: Text('MOZO', style: TextStyle(fontWeight: FontWeight.w800, color: textColor))),
                  DataColumn(label: Text('ESTADO AL ANULAR', style: TextStyle(fontWeight: FontWeight.w800, color: textColor))),
                  DataColumn(label: Text('HORA', style: TextStyle(fontWeight: FontWeight.w800, color: textColor))),
                  DataColumn(label: Text('MONTO PERDIDO', style: TextStyle(fontWeight: FontWeight.w800, color: textColor))),
                ],
                rows: cancelled.map((o) {
                  final cancelTime = o.cancelledAt ?? o.createdAt;
                  final timeStr = cancelTime != null
                    ? '${cancelTime.hour.toString().padLeft(2,'0')}:${cancelTime.minute.toString().padLeft(2,'0')}'
                    : '--:--';
                  
                  // Determine label and color for cancelledFromStatus
                  final fromStatus = o.cancelledFromStatus ?? 'pending';
                  String statusLabel;
                  Color statusColor;
                  switch (fromStatus) {
                    case 'ready':
                      statusLabel = '⚠️ LISTO';
                      statusColor = Colors.orange;
                      break;
                    case 'preparing':
                      statusLabel = '🔥 EN PREP.';
                      statusColor = Colors.deepOrange;
                      break;
                    default:
                      statusLabel = 'PENDIENTE';
                      statusColor = AppColors.grey;
                  }

                  return DataRow(cells: [
                    DataCell(Text('#${o.id.substring(o.id.length >= 4 ? o.id.length - 4 : 0)}', style: TextStyle(fontWeight: FontWeight.bold, color: textColor))),
                    DataCell(Text(
                      o.isDelivery
                          ? '🛍️ ${o.customerName ?? 'Para Llevar'}'
                          : 'MESA ${o.tableNumber}',
                      style: TextStyle(color: textColor),
                    )),
                    DataCell(Text(o.waiterName, style: TextStyle(color: textColor))),
                    DataCell(Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: statusColor.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                      child: Text(statusLabel, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w900)),
                    )),
                    DataCell(Text(timeStr, style: TextStyle(color: textColor.withOpacity(0.6)))),
                    DataCell(Text('S/ ${o.total.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.red))),
                  ]);
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentOrdersSection(OrderProvider provider, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    final recent = provider.paidOrders.reversed.take(10).toList();
    return Container(
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Ventas Recientes',
                    style: TextStyle(
                        color: Colors.green,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
                TextButton(
                    onPressed: () {},
                    child: const Text('Ver todo',
                        style: TextStyle(
                            color: AppColors.green,
                            fontWeight: FontWeight.w700))),
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                  child: Text('No hay ventas registradas',
                      style: TextStyle(color: AppColors.grey))),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                horizontalMargin: 24,
                columnSpacing: isMobile ? 20 : 40,
                columns: const [
                  DataColumn(
                      label: Text('TICKET',
                          style: TextStyle(fontWeight: FontWeight.w800))),
                  DataColumn(
                      label: Text('MESA',
                          style: TextStyle(fontWeight: FontWeight.w800))),
                  DataColumn(
                      label: Text('MÉTODO',
                          style: TextStyle(fontWeight: FontWeight.w800))),
                  DataColumn(
                      label: Text('TOTAL',
                          style: TextStyle(fontWeight: FontWeight.w800))),
                ],
                rows: recent
                    .map((o) => DataRow(cells: [
                          DataCell(Text('#${o.id.substring(o.id.length - 4)}',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: textColor))),
                          DataCell(Text(
                            o.isDelivery
                              ? '🛍️ ${o.customerName ?? 'Para Llevar'}'
                              : 'MESA ${o.tableNumber}',
                            style: TextStyle(color: textColor),
                          )),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                color: isDark ? Colors.white.withOpacity(0.05) : Colors.black12,
                                borderRadius: BorderRadius.circular(6)),
                            child: Text(o.paymentMethod ?? 'EFECTIVO',
                                style: TextStyle(
                                    color: textColor.withOpacity(0.4),
                                    fontSize: 10, fontWeight: FontWeight.bold)),
                          )),
                          DataCell(Text('S/ ${o.total.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.green))),
                        ]))
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildKpiCard(String title, String value, String change, IconData icon,
      bool isPositive, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 24),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isMobile ? MainAxisAlignment.start : MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: EdgeInsets.all(isMobile ? 6 : 10),
                decoration: BoxDecoration(
                    color: AppColors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: AppColors.green, size: isMobile ? 18 : 24),
              ),
              if (!isMobile)
                Icon(isPositive ? Icons.trending_up : Icons.trending_down,
                    color: isPositive ? AppColors.green : AppColors.red,
                    size: 20),
            ],
          ),
          const SizedBox(height: 4),
          Text(title,
              style: TextStyle(
                  color: isDark ? Colors.white70 : AppColors.grey, fontSize: isMobile ? 12 : 14)),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  color: textColor,
                  fontSize: isMobile ? 18 : 28,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Row(
            children: [
              Text(change,
                  style: TextStyle(
                      color: isPositive ? AppColors.greenDark : AppColors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: isMobile ? 10 : 12)),
              if (!isMobile)
                const Text(' vs. semana pasada',
                    style: TextStyle(color: AppColors.lightGrey, fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildSalesChartSection(OrderProvider orderProvider, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      height: isMobile ? 300 : 400,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ventas de la Semana',
              style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 24),
          Expanded(child: _buildWeeklySalesChart(orderProvider.paidOrders)),
        ],
      ),
    );
  }

  Widget _buildTopProductsSection(OrderProvider orderProvider, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      height: isMobile ? 350 : 400,
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Productos MÁS vendidos',
                style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
          ),
          Divider(height: 1, color: borderColor),
          Expanded(
            child: Builder(builder: (context) {
              final now = DateTime.now();
              final List<OrderModel> todayOrders =
                  orderProvider.paidOrders.where((OrderModel order) {
                if (order.paidAt == null) return false;
                return order.paidAt!.year == now.year &&
                    order.paidAt!.month == now.month &&
                    order.paidAt!.day == now.day;
              }).toList();

              final itemCounts = <String, int>{};
              final itemRevenue = <String, double>{};

              for (OrderModel order in todayOrders) {
                for (OrderItem item in order.items) {
                  itemCounts[item.productName] =
                      (itemCounts[item.productName] ?? 0) + item.quantity;
                  itemRevenue[item.productName] =
                      (itemRevenue[item.productName] ?? 0) +
                          item.totalItemPrice;
                }
              }

              if (itemCounts.isEmpty) {
                return const Center(
                    child: Text('Aún no hay ventas hoy',
                        style: TextStyle(color: AppColors.grey)));
              }

              final sortedItems = itemCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));

              return ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: sortedItems.length > 5 ? 5 : sortedItems.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: borderColor),
                itemBuilder: (context, index) {
                  final entry = sortedItems[index];
                  final revenue = itemRevenue[entry.key] ?? 0.0;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.background,
                      child: Text('${index + 1}',
                          style: const TextStyle(
                              color: AppColors.headerDark,
                              fontSize: 10,
                              fontWeight: FontWeight.bold)),
                    ),
                    title: Text(entry.key,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            color: AppColors.headerDark)),
                    subtitle: Text('${entry.value} vendidos',
                        style: const TextStyle(color: AppColors.grey, fontSize: 10)),
                    trailing: Text('S/ ${revenue.toStringAsFixed(2)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: AppColors.green)),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  // Vista 2: Gestión de Menú
  Widget _buildMenuView(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    final provider = context.watch<ProductProvider>();
    final products = provider.products;

    return Container(
      margin: EdgeInsets.all(isMobile ? 16 : 32),
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Toolbar Interno
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Catálogo de Productos',
                    style: TextStyle(
                        fontSize: isMobile ? 16 : 18,
                        fontWeight: FontWeight.w700,
                        color: textColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _showProductDialog(null),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(isMobile ? 'Nuevo' : 'Nuevo Producto'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 12 : 20, vertical: 16),
                  ),
                )
              ],
            ),
          ),

          Divider(height: 1, color: borderColor),

          // Encabezado de Tabla
          if (!isMobile)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF9FAFB),
              child: Row(
                children: [
                  Expanded(
                      flex: 3,
                      child: Text('CATEGORÍA',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  Expanded(
                      flex: 4,
                      child: Text('PRODUCTO',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  Expanded(
                      flex: 2,
                      child: Text('PRECIO',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  Expanded(
                      flex: 2,
                      child: Text('ESTADO',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  SizedBox(width: 100), // Actions
                ],
              ),
            ),

          Divider(height: 1, color: borderColor),

          // Lista Principal
          Expanded(
            child: provider.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.green))
                : products.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inventory_2_outlined,
                                size: 60,
                                color: AppColors.grey.withOpacity(0.5)),
                            const SizedBox(height: 16),
                            const Text('El inventario está vacío',
                                style: TextStyle(
                                    color: AppColors.grey, fontSize: 16)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: products.length,
                        separatorBuilder: (_, __) => const Divider(
                            height: 1, color: AppColors.lightGrey),
                        itemBuilder: (context, index) {
                          final product = products[index];
                          return _buildProductRow(product, isMobile);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductRow(ProductModel product, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor.withOpacity(0.5))),
      child: isMobile
          ? Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.lightGrey.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(8),
                        image: product.imageUrl.isNotEmpty
                            ? DecorationImage(
                                image: CachedNetworkImageProvider(
                                  ImageUtils.getOptimizedUrl(product.imageUrl, width: 200)
                                ),
                                fit: BoxFit.cover)
                            : null,
                      ),
                      child: product.imageUrl.isEmpty
                          ? const Icon(Icons.image_outlined,
                              color: AppColors.grey, size: 18)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(product.name,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                  fontSize: 14)),
                          Text(
                            product.variations.isNotEmpty
                                ? 'Desde S/ ${product.variations.map((v) => (v["price"] as num).toDouble()).reduce((a, b) => a < b ? a : b).toStringAsFixed(2)}'
                                : 'S/ ${product.price.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.green,
                                fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined,
                          color: AppColors.grey, size: 18),
                      onPressed: () => _showProductDialog(product),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Consumer<CategoryProvider>(builder: (context, catProv, _) {
                        final catName = catProv.categories
                            .firstWhere((c) => c.id == product.categoryId,
                                orElse: () => CategoryModel(
                                    id: '', name: 'No Categoría', iconName: ''))
                            .name;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.lightGrey.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            catName.toUpperCase(),
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 10,
                                color: textColor.withOpacity(0.7)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: product.isAvailable
                                ? AppColors.green
                                : AppColors.red,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          product.isAvailable ? 'Activo' : 'Agotado',
                          style: TextStyle(
                            color: product.isAvailable
                                ? AppColors.greenDark
                                : AppColors.red,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.red, size: 18),
                      onPressed: () => _confirmDelete(product),
                      tooltip: 'Eliminar',
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Consumer<CategoryProvider>(builder: (context, catProv, _) {
                    final catName = catProv.categories
                        .firstWhere((c) => c.id == product.categoryId,
                            orElse: () => CategoryModel(
                                id: '', name: 'No Categoría', iconName: ''))
                        .name;
                    return Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: AppColors.lightGrey.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        catName.toUpperCase(),
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                            color: textColor.withOpacity(0.7)),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }),
                ),
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.lightGrey.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                          image: product.imageUrl.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(product.imageUrl),
                                  fit: BoxFit.cover)
                              : null,
                        ),
                        child: product.imageUrl.isEmpty
                            ? const Icon(Icons.image_outlined,
                                color: AppColors.grey, size: 18)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          product.name,
                          style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: textColor,
                              fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        product.variations.isNotEmpty
                            ? 'Desde S/ ${product.variations.map((v) => (v["price"] as num).toDouble()).reduce((a, b) => a < b ? a : b).toStringAsFixed(2)}'
                            : 'S/ ${product.price.toStringAsFixed(2)}',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: textColor,
                            fontSize: 14),
                      ),
                      if (product.variations.isNotEmpty)
                        Text('${product.variations.length} tamaños',
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.grey)),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: product.isAvailable
                              ? AppColors.green
                              : AppColors.red,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        product.isAvailable ? 'Activo' : 'Agotado',
                        style: TextStyle(
                          color: product.isAvailable
                              ? AppColors.greenDark
                              : AppColors.red,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 100,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined,
                            color: AppColors.grey, size: 18),
                        onPressed: () => _showProductDialog(product),
                        tooltip: 'Editar',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.red, size: 18),
                        onPressed: () => _confirmDelete(product),
                        tooltip: 'Eliminar',
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // --- MÉTODOS DE FORMULARIO CRUD ---

  void _showProductDialog(ProductModel? product) {
    final bool isMobile = MediaQuery.of(context).size.width < 1100;
    final isEditing = product != null;
    final nameCtrl = TextEditingController(text: isEditing ? product.name : '');
    final descCtrl =
        TextEditingController(text: isEditing ? product.description : '');
    final priceCtrl =
        TextEditingController(text: isEditing ? product.price.toString() : '');
    String selectedCategoryId = isEditing ? product.categoryId : '';
    final imgCtrl =
        TextEditingController(text: isEditing ? product.imageUrl : '');
    bool isAvailable = isEditing ? product.isAvailable : true;
    bool isLoading = false;
    List<Map<String, dynamic>> variations =
        isEditing ? List<Map<String, dynamic>>.from(product.variations) : [];

    Uint8List? selectedImageBytes;
    String? selectedImageName;

    final picker = ImagePicker();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(
                      isEditing
                          ? Icons.edit_rounded
                          : Icons.add_circle_outline_rounded,
                      color: AppColors.headerDark),
                  const SizedBox(width: 8),
                  Text(isEditing ? 'Editar Producto' : 'Nuevo Producto',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
              content: SizedBox(
                width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Nombre del Producto',
                            border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: descCtrl,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                            labelText: 'Descripción (Ingredientes, detalles)',
                            border: OutlineInputBorder()),
                      ),
                      const SizedBox(height: 16),
                      Consumer<CategoryProvider>(
                          builder: (context, catProv, _) {
                        final cats = catProv.categories;
                        // Si está vacío y hay categorías, auto-seleccionar la primera
                        if (selectedCategoryId.isEmpty && cats.isNotEmpty) {
                          selectedCategoryId = cats.first.id;
                        }
                        return DropdownButtonFormField<String>(
                          value: cats.any((c) => c.id == selectedCategoryId)
                              ? selectedCategoryId
                              : null,
                          decoration: const InputDecoration(
                              labelText: 'Categoría',
                              border: OutlineInputBorder()),
                          items: cats
                              .map((c) => DropdownMenuItem(
                                  value: c.id, child: Text(c.name)))
                              .toList(),
                          onChanged: (val) {
                            if (val != null)
                              setDialogState(() => selectedCategoryId = val);
                          },
                          hint: const Text('Seleccionar...'),
                        );
                      }),
                      const SizedBox(height: 16),
                      if (variations.isEmpty)
                        TextField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Precio (S/)',
                              border: OutlineInputBorder(),
                              prefixText: 'S/ '),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: AppColors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8)),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: AppColors.green, size: 20),
                              SizedBox(width: 8),
                              Expanded(
                                  child: Text(
                                      'El precio base se calculará automáticamente desde la variante más económica.',
                                      style: TextStyle(
                                          color: AppColors.greenDark,
                                          fontSize: 13))),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                      // Image Picker Section
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: imgCtrl,
                              readOnly: true,
                              decoration: const InputDecoration(
                                  labelText: 'Imagen (Local o URL)',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.image_outlined)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () async {
                              final pickedFile = await picker.pickImage(
                                  source: ImageSource.gallery);
                              if (pickedFile != null) {
                                final bytes = await pickedFile.readAsBytes();
                                setDialogState(() {
                                  selectedImageBytes = bytes;
                                  selectedImageName = pickedFile.name;
                                  imgCtrl.text =
                                      'Archivo seleccionado: ${pickedFile.name}';
                                });
                              }
                            },
                            style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.background,
                                foregroundColor: AppColors.headerDark,
                                side: const BorderSide(
                                    color: AppColors.lightGrey),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 20),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8))),
                            child: const Icon(Icons.attach_file_rounded),
                          ),
                        ],
                      ),
                      if (selectedImageBytes != null ||
                          (isEditing && product.imageUrl.isNotEmpty))
                        Container(
                          margin: const EdgeInsets.only(top: 16),
                          height: 120,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.lightGrey.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(8),
                            image: selectedImageBytes != null
                                ? DecorationImage(
                                    image: MemoryImage(selectedImageBytes!),
                                    fit: BoxFit.cover)
                                  : (product!.imageUrl.isNotEmpty
                                      ? DecorationImage(
                                          image: CachedNetworkImageProvider(
                                            ImageUtils.getOptimizedUrl(product.imageUrl, width: 400)
                                          ),
                                          fit: BoxFit.cover)
                                      : null),
                          ),
                        ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        title: const Text('¿Disponible para la venta?',
                            style: TextStyle(fontWeight: FontWeight.w600)),
                        activeColor: AppColors.green,
                        value: isAvailable,
                        onChanged: (val) =>
                            setDialogState(() => isAvailable = val),
                        contentPadding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: 16),
                      const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Variantes (Tamaños o Tipos)',
                              style: TextStyle(fontWeight: FontWeight.w600))),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                            border: Border.all(color: AppColors.lightGrey),
                            borderRadius: BorderRadius.circular(8)),
                        child: Column(
                          children: [
                            ...variations.asMap().entries.map((entry) {
                              final index = entry.key;
                              final variation = entry.value;
                              return ListTile(
                                dense: true,
                                title: Text(variation['name'] ?? ''),
                                subtitle: Text(
                                    'S/ ${(variation["price"] as num).toDouble().toStringAsFixed(2)}'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      color: AppColors.red, size: 18),
                                  onPressed: () => setDialogState(
                                      () => variations.removeAt(index)),
                                ),
                              );
                            }),
                            TextButton.icon(
                              onPressed: () {
                                _showVariationDialog(context, (name, price) {
                                  setDialogState(() {
                                    variations
                                        .add({'name': name, 'price': price});
                                  });
                                });
                              },
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Añadir Variante'),
                            )
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                if (!isLoading)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar',
                        style: TextStyle(color: AppColors.grey)),
                  ),
                ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () async {
                          final price = variations.isNotEmpty
                              ? (variations
                                  .map((v) => (v['price'] as num).toDouble())
                                  .reduce((a, b) => a < b ? a : b))
                              : (double.tryParse(priceCtrl.text) ?? 0);
                          if (nameCtrl.text.isEmpty ||
                              selectedCategoryId.isEmpty ||
                              (variations.isEmpty && price <= 0)) {
                            ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                                content: Text(
                                    'Por favor, completa todos los campos correctamente.'),
                                backgroundColor: AppColors.red));
                            return;
                          }

                          setDialogState(() => isLoading = true);

                          final provider = context.read<ProductProvider>();
                          String finalImageUrl =
                              isEditing ? product.imageUrl : '';

                          try {
                            // Subir a Storage si se seleccionó archivo local
                            if (selectedImageBytes != null &&
                                selectedImageName != null) {
                              final uniqueName =
                                  '${DateTime.now().millisecondsSinceEpoch}_$selectedImageName';
                              finalImageUrl = await provider.uploadImage(
                                  selectedImageBytes!, uniqueName);
                            }

                            final newProduct = ProductModel(
                              id: isEditing ? product.id : '',
                              name: nameCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              categoryId: selectedCategoryId,
                              price: price,
                              variations: variations,
                              imageUrl: finalImageUrl,
                              isAvailable: isAvailable,
                            );

                            if (isEditing) {
                              await provider.updateProduct(newProduct);
                            } else {
                              await provider.addProduct(newProduct);
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: AppColors.red));
                              setDialogState(() => isLoading = false);
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: Colors.white),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text(isEditing ? 'Guardar Cambios' : 'Crear Producto'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDelete(ProductModel product) {
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Eliminar Producto',
                  style: TextStyle(
                      color: AppColors.red, fontWeight: FontWeight.bold)),
              content: Text(
                  '¿Estás seguro que deseas eliminar "${product.name}"? Esta acción no se puede deshacer.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar',
                        style: TextStyle(color: AppColors.grey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      foregroundColor: Colors.white),
                  onPressed: () async {
                    Navigator.pop(ctx); // Close dialog first
                    try {
                      await context
                          .read<ProductProvider>()
                          .deleteProduct(product.id);
                      if (mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Producto eliminado'),
                                backgroundColor: AppColors.green));
                    } catch (e) {
                      if (mounted)
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('Error: $e'),
                            backgroundColor: AppColors.red));
                    }
                  },
                  child: const Text('Eliminar'),
                ),
              ],
            ));
  }

  void _showVariationDialog(
      BuildContext context, Function(String, double) onAdd) {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final bool isMobile = MediaQuery.of(context).size.width < 1100;

    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Añadir Variante'),
              content: SizedBox(
                width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                            labelText: 'Nombre (ej. Familiar)')),
                    const SizedBox(height: 16),
                    TextField(
                        controller: priceCtrl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Precio (S/)')),
                  ],
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar')),
                ElevatedButton(
                  onPressed: () {
                    final price = double.tryParse(priceCtrl.text) ?? 0;
                    if (nameCtrl.text.isNotEmpty && price > 0) {
                      onAdd(nameCtrl.text.trim(), price);
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('Añadir'),
                ),
              ],
            ));
  }

  // --- VISTAS INTERNAS CATEGORIAS ---
  Widget _buildCategoryView(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    final provider = context.watch<CategoryProvider>();
    final categories = provider.categories;

    return Container(
      margin: EdgeInsets.all(isMobile ? 16 : 32),
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Gestión de Categorías',
                    style: TextStyle(
                        fontSize: isMobile ? 16 : 18,
                        fontWeight: FontWeight.w700,
                        color: textColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _showCategoryDialog(null),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(isMobile ? 'Nuevo' : 'Nueva Categoría'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 12 : 20, vertical: 16),
                  ),
                )
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          if (!isMobile)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF9FAFB),
              child: Row(
                children: [
                  Expanded(
                      flex: 2,
                      child: Text('ORDEN',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  Expanded(
                      flex: 4,
                      child: Text('NOMBRE',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  Expanded(
                      flex: 2,
                      child: Text('ESTADO',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  SizedBox(width: 100),
                ],
              ),
            ),
          Divider(height: 1, color: borderColor),
          Expanded(
            child: provider.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.green))
                : categories.isEmpty
                    ? Center(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                            Icon(Icons.category_outlined,
                                size: 60,
                                color: AppColors.grey.withOpacity(0.5)),
                            const SizedBox(height: 16),
                            const Text('No hay categorías configuradas',
                                style: TextStyle(
                                    color: AppColors.grey, fontSize: 16))
                          ]))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: categories.length,
                        separatorBuilder: (_, __) => Divider(
                            height: 1, color: borderColor),
                        itemBuilder: (context, index) {
                          return _buildCategoryRow(categories[index], isMobile);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryRow(CategoryModel category, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor.withOpacity(0.5))),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(10),
              image: category.imageUrl != null && category.imageUrl!.isNotEmpty
                  ? DecorationImage(
                      image: CachedNetworkImageProvider(
                        ImageUtils.getOptimizedUrl(category.imageUrl!, width: 200)
                      ),
                      fit: BoxFit.cover)
                  : null,
            ),
            child: category.imageUrl == null || category.imageUrl!.isEmpty
                ? Icon(Icons.category_rounded,
                    color: textColor, size: 20)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(category.name,
                    style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                Text(
                  'Cocina ${category.station}',
                  style: TextStyle(
                    color: category.station == '1' ? AppColors.red : AppColors.green,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: AppColors.grey, size: 18),
              onPressed: () => _showCategoryDialog(category)),
          IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.red, size: 18),
              onPressed: () => _confirmDeleteCategory(category)),
        ],
      ),
    );
  }

  void _showCategoryDialog(CategoryModel? category) {
    final bool isMobile = MediaQuery.of(context).size.width < 1100;
    final isEditing = category != null;
    final nameCtrl =
        TextEditingController(text: isEditing ? category.name : '');
    final orderCtrl = TextEditingController(
        text: isEditing ? category.sortOrder.toString() : '0');
    String selectedStation = isEditing ? category.station : '1';
    bool isActive = isEditing ? category.isActive : true;
    bool isLoading = false;
    Uint8List? selectedImageBytes;
    String? selectedImageName;
    final picker = ImagePicker();

    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
                  title:
                      Text(isEditing ? 'Editar Categoría' : 'Nueva Categoría'),
                  content: SizedBox(
                    width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 350,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                              controller: nameCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Nombre',
                                  border: OutlineInputBorder())),
                          const SizedBox(height: 16),
                          TextField(
                              controller: orderCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'Orden de aparición',
                                  border: OutlineInputBorder())),
                          const SizedBox(height: 16),
                          // Image Picker para Categoría
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  selectedImageName ?? (isEditing && (category.imageUrl?.isNotEmpty ?? false) ? 'Imagen actual cargada' : 'Sin imagen seleccionada'),
                                  style: const TextStyle(fontSize: 12, color: AppColors.grey),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () async {
                                  final pickedFile = await picker.pickImage(source: ImageSource.gallery);
                                  if (pickedFile != null) {
                                    final bytes = await pickedFile.readAsBytes();
                                    setDialogState(() {
                                      selectedImageBytes = bytes;
                                      selectedImageName = pickedFile.name;
                                    });
                                  }
                                },
                                child: const Icon(Icons.image_search_rounded, size: 18),
                              ),
                            ],
                          ),
                          if (selectedImageBytes != null || (isEditing && (category.imageUrl?.isNotEmpty ?? false)))
                            Container(
                              margin: const EdgeInsets.only(top: 8),
                              height: 80,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                image: selectedImageBytes != null
                                  ? DecorationImage(image: MemoryImage(selectedImageBytes!), fit: BoxFit.cover)
                                  : DecorationImage(
                                      image: CachedNetworkImageProvider(
                                        ImageUtils.getOptimizedUrl(category!.imageUrl!, width: 200)
                                      ), 
                                      fit: BoxFit.cover
                                    ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          SwitchListTile(
                              title: const Text('¿Categoría Activa?'),
                              activeColor: AppColors.green,
                              value: isActive,
                              onChanged: (v) => setDialogState(() => isActive = v)),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            value: selectedStation,
                            decoration: const InputDecoration(
                                labelText: 'Estación de Cocina',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.soup_kitchen_rounded)),
                            items: const [
                              DropdownMenuItem(value: '1', child: Text('Cocina 1 (Pizzas/Alitas)')),
                              DropdownMenuItem(value: '2', child: Text('Cocina 2 (Piqueos/Mesa)')),
                            ],
                            onChanged: (v) {
                              if (v != null) setDialogState(() => selectedStation = v);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    if (!isLoading)
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancelar',
                              style: TextStyle(color: AppColors.grey))),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.green,
                          foregroundColor: Colors.white),
                      onPressed: isLoading
                          ? null
                          : () async {
                              if (nameCtrl.text.isEmpty) return;
                              setDialogState(() => isLoading = true);
                              final prov = context.read<CategoryProvider>();

                              String? finalImageUrl = isEditing ? category.imageUrl : null;
                              try {
                                if (selectedImageBytes != null && selectedImageName != null) {
                                  finalImageUrl = await prov.uploadImage(selectedImageBytes!, selectedImageName!);
                                }

                                final newCat = CategoryModel(
                                    id: isEditing ? category.id : '',
                                    name: nameCtrl.text.trim(),
                                    iconName: isEditing
                                        ? category.iconName
                                        : 'local_pizza',
                                    imageUrl: finalImageUrl,
                                    sortOrder: int.tryParse(orderCtrl.text) ?? 0,
                                    station: selectedStation,
                                    isActive: isActive);

                                if (isEditing)
                                  await prov.updateCategory(newCat);
                                else
                                  await prov.addCategory(newCat);
                                if (ctx.mounted) Navigator.pop(ctx);
                              } catch (e) {
                                setDialogState(() => isLoading = false);
                              }
                            },
                      child: isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : Text(isEditing ? 'Guardar Cambios' : 'Crear'),
                    )
                  ],
                )));
  }

  void _confirmDeleteCategory(CategoryModel category) {
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Eliminar Categoría'),
              content: Text(
                  '¿Seguro que deseas eliminar la categoría "${category.name}"? Los productos vinculados se verán afectados.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar',
                        style: TextStyle(color: AppColors.grey))),
                ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        foregroundColor: Colors.white),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await context
                          .read<CategoryProvider>()
                          .deleteCategory(category.id);
                    },
                    child: const Text('Eliminar Acceso'))
              ],
            ));
  }

  // --- GESTIÓN DE MESAS ---

  Widget _buildTableView(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    final tableProvider = context.watch<TableProvider>();
    final tables = tableProvider.tables;

    return Container(
      margin: EdgeInsets.all(isMobile ? 16 : 32),
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Listado de Mesas',
                    style: TextStyle(
                        fontSize: isMobile ? 16 : 18,
                        fontWeight: FontWeight.w700,
                        color: textColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _showTableDialog(null),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(isMobile ? 'Nuevo' : 'Nueva Mesa'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 12 : 20, vertical: 16),
                  ),
                )
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          if (!isMobile)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF9FAFB),
              child: Row(
                children: [
                  Expanded(
                      flex: 2,
                      child: Text('NÚMERO',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  Expanded(
                      flex: 2,
                      child: Text('CAPACIDAD',
                          style: TextStyle(
                              color: AppColors.darkGrey,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  Expanded(
                      flex: 3,
                      child: Text('ESTADO',
                          style: TextStyle(
                              color: AppColors.darkGrey,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  SizedBox(width: 100),
                ],
              ),
            ),
          Divider(height: 1, color: borderColor),
          Expanded(
            child: tableProvider.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.green))
                : tables.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.table_restaurant_outlined,
                                size: 60,
                                color: AppColors.grey.withOpacity(0.5)),
                            const SizedBox(height: 16),
                            const Text('No hay mesas configuradas',
                                style: TextStyle(
                                    color: AppColors.grey, fontSize: 16)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: tables.length,
                        separatorBuilder: (_, __) => Divider(
                            height: 1, color: borderColor),
                        itemBuilder: (context, index) {
                          final table = tables[index];
                          return _buildTableRow(table, isMobile);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(TableModel table, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(isMobile ? 12 : 20),
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor.withOpacity(0.5))),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.table_restaurant_rounded,
                color: textColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text('MESA ${table.tableNumber}',
                    style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                Text('CAPACIDAD: ${table.capacity} PERSONAS',
                    style: const TextStyle(color: AppColors.grey, fontSize: 11)),
              ],
            ),
          ),
          IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: AppColors.grey, size: 18),
              onPressed: () => _showTableDialog(table)),
          IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.red, size: 18),
              onPressed: () => _confirmDeleteTable(table)),
        ],
      ),
    );
  }

  void _showTableDialog(TableModel? table) {
    final bool isMobile = MediaQuery.of(context).size.width < 1100;
    final numController =
        TextEditingController(text: table?.tableNumber.toString() ?? '');
    final capController =
        TextEditingController(text: table?.capacity.toString() ?? '4');
    String status = table?.status ?? 'available';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(table == null ? 'Nueva Mesa' : 'Editar Mesa',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 350,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: numController,
                  decoration: InputDecoration(
                    labelText: 'Número de Mesa',
                    hintText: 'Ej: 05, A1...',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: capController,
                  decoration: InputDecoration(
                    labelText: 'Capacidad',
                    hintText: 'Número de personas',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: InputDecoration(
                    labelText: 'Estado Inicial',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'available', child: Text('Disponible')),
                    DropdownMenuItem(value: 'occupied', child: Text('Ocupada')),
                  ],
                  onChanged: (v) => setDialogState(() => status = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar',
                  style: TextStyle(color: AppColors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (numController.text.isEmpty) return;

                final newTable = TableModel(
                  id: table?.id ?? '',
                  tableNumber: numController.text,
                  capacity: int.tryParse(capController.text) ?? 4,
                  status: status,
                  currentOrderId: table?.currentOrderId,
                );
                try {
                  if (table == null) {
                    await context.read<TableProvider>().addTable(newTable);
                  } else {
                    await context.read<TableProvider>().updateTable(newTable);
                  }
                  if (mounted) Navigator.pop(context);
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('Error: $e'),
                          backgroundColor: AppColors.red),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.headerDark,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Guardar Mesa',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteTable(TableModel table) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Mesa'),
        content: Text(
            '¿Estás seguro de que deseas eliminar la Mesa ${table.tableNumber}? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              await context.read<TableProvider>().deleteTable(table.id);
              if (mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            child:
                const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  // --- GESTIÓN DE EMPLEADOS ---

  Widget _buildEmployeeView(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    final userProvider = context.watch<UserProvider>();
    final users = userProvider.users;

    return Container(
      margin: EdgeInsets.all(isMobile ? 16 : 32),
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Gestión del Equipo',
                    style: TextStyle(
                        fontSize: isMobile ? 16 : 18,
                        fontWeight: FontWeight.w700,
                        color: textColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _showUserDialog(null),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: Text(isMobile ? 'Nuevo' : 'Nuevo Empleado'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                    padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 12 : 20, vertical: 16),
                  ),
                )
              ],
            ),
          ),
          Divider(height: 1, color: borderColor),
          if (!isMobile)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              color: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF9FAFB),
              child: Row(
                children: [
                  Expanded(
                      flex: 3,
                      child: Text('NOMBRE',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  Expanded(
                      flex: 3,
                      child: Text('CORREO',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  Expanded(
                      flex: 2,
                      child: Text('ROL',
                          style: TextStyle(
                              color: textColor.withOpacity(0.6),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              letterSpacing: 0.5))),
                  SizedBox(width: 100),
                ],
              ),
            ),
          Divider(height: 1, color: borderColor),
          Expanded(
            child: userProvider.isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.green))
                : users.isEmpty
                    ? Center(
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                            Icon(Icons.people_outline,
                                size: 60,
                                color: AppColors.grey.withOpacity(0.5)),
                            const SizedBox(height: 16),
                            const Text('No hay empleados registrados',
                                style: TextStyle(
                                    color: AppColors.grey, fontSize: 16))
                          ]))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: users.length,
                        separatorBuilder: (_, __) => Divider(
                            height: 1, color: borderColor),
                        itemBuilder: (context, index) {
                          return _buildEmployeeRow(users[index], isMobile);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeRow(UserModel user, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor.withOpacity(0.5))),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: _getRoleColor(user.role).withOpacity(0.1),
            child: Text(user.name[0].toUpperCase(),
                style: TextStyle(
                    color: _getRoleColor(user.role),
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text(user.name,
                    style: TextStyle(
                        color: textColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
                Text(user.role.toUpperCase(),
                    style: TextStyle(
                        color: _getRoleColor(user.role),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1)),
              ],
            ),
          ),
          IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: AppColors.grey, size: 18),
              onPressed: () => _showUserDialog(user)),
          IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.red, size: 18),
              onPressed: () => _confirmDeleteUser(user)),
        ],
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return AppColors.red;
      case 'waiter':
        return AppColors.green;
      case 'kitchen':
        return AppColors.yellowOrangeDark;
      case 'cashier':
        return Colors.blue;
      default:
        return AppColors.grey;
    }
  }

  void _showUserDialog(UserModel? user) {
    final isEditing = user != null;
    final nameCtrl = TextEditingController(text: isEditing ? user.name : '');
    final emailCtrl = TextEditingController(text: isEditing ? user.email : '');
    final passCtrl = TextEditingController(); // Nuevo campo de contraseña
    String selectedRole = isEditing ? user.role : 'waiter';
    bool isLoading = false;
    bool obscurePassword = true;

    final bool isMobile = MediaQuery.of(context).size.width < 1100;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(isEditing ? 'Editar Empleado' : 'Nuevo Empleado',
              style: const TextStyle(fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: isMobile ? MediaQuery.of(context).size.width * 0.8 : 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                if (!isEditing)
                  TextField(
                      controller: passCtrl,
                      obscureText: obscurePassword,
                      decoration: InputDecoration(
                          labelText: 'Contraseña Inicial',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 20),
                            onPressed: () => setDialogState(() => obscurePassword = !obscurePassword),
                          ),
                          hintText: 'Mínimo 6 caracteres')),
                const SizedBox(height: 16),
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Nombre Completo',
                        border: OutlineInputBorder())),
                const SizedBox(height: 16),
                TextField(
                    controller: emailCtrl,
                    enabled: !isEditing,
                    decoration: InputDecoration(
                        labelText: 'Correo Electrónico',
                        filled: isEditing,
                        fillColor: isEditing ? Colors.black12 : null,
                        border: const OutlineInputBorder())),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedRole,
                  decoration: const InputDecoration(
                      labelText: 'Rol en el Restaurante',
                      border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(
                        value: 'waiter', child: Text('Mozo / Waiter')),
                    DropdownMenuItem(
                        value: 'kitchen', child: Text('Cocinero / Kitchen')),
                    DropdownMenuItem(
                        value: 'cashier', child: Text('Cajero / Cashier')),
                    DropdownMenuItem(
                        value: 'admin', child: Text('Administrador / Admin')),
                  ],
                  onChanged: (v) => setDialogState(() => selectedRole = v!),
                ),
                ],
              ),
            ),
          ),
          actions: [
            if (!isLoading)
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancelar',
                      style: TextStyle(color: AppColors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.headerDark,
                  foregroundColor: Colors.white),
              onPressed: isLoading
                  ? null
                  : () async {
                      if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty) return;
                      if (!isEditing && passCtrl.text.length < 6) {
                        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('La contraseña debe tener al menos 6 caracteres')));
                        return;
                      }

                      setDialogState(() => isLoading = true);
                      
                      try {
                        final authProv = context.read<AuthProvider>();
                        final userProv = context.read<UserProvider>();

                        if (isEditing) {
                          final updatedUser = UserModel(
                            uid: user.uid,
                            email: emailCtrl.text.trim(),
                            role: selectedRole,
                            name: nameCtrl.text.trim()
                          );
                          await userProv.updateUser(updatedUser);
                        } else {
                          // 1. Crear en Firebase Auth (sin cerrar sesión de admin)
                          final credential = await authProv.createSecondaryUser(
                            emailCtrl.text.trim(), 
                            passCtrl.text.trim()
                          );

                          // 2. Guardar en Firestore con el UID obtenido
                          final newUser = UserModel(
                            uid: credential.user!.uid,
                            email: emailCtrl.text.trim(),
                            role: selectedRole,
                            name: nameCtrl.text.trim()
                          );
                          await userProv.addUser(newUser);
                        }
                        
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: AppColors.red));
                        }
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text(isEditing ? 'Actualizar' : 'Registrar'),
            )
          ],
        ),
      ),
    );
  }

  void _confirmDeleteUser(UserModel user) {
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text('Eliminar del Equipo'),
              content: Text(
                  '¿Seguro que deseas eliminar a "${user.name}"? Seguirá existiendo en Auth pero perderá sus permisos de Kimsa.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar',
                        style: TextStyle(color: AppColors.grey))),
                ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        foregroundColor: Colors.white),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await context.read<UserProvider>().deleteUser(user.uid);
                    },
                    child: const Text('Eliminar Acceso'))
              ],
            ));
  }


  // --- AJUSTES DEL NEGOCIO ---

  Widget _buildSettingsView(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.02) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : AppColors.lightGrey;
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    final provider = context.watch<ConfigProvider>();
    final config = provider.config;

    if (provider.isLoading)
      return const Center(
          child: CircularProgressIndicator(color: AppColors.green));

    final nameCtrl = TextEditingController(text: config['businessName'] ?? '');
    final addrCtrl = TextEditingController(text: config['address'] ?? '');
    final phoneCtrl = TextEditingController(text: config['phone'] ?? '');
    final curCtrl = TextEditingController(text: config['currency'] ?? 'S/');
    final pinCtrl = TextEditingController(text: config['cancelPin'] ?? '1234');

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Configuración General',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: textColor)),
          const SizedBox(height: 8),
          const Text(
              'Administra la información básica de tu restaurante que aparecerá en los comprobantes.',
              style: TextStyle(color: AppColors.grey)),
          const SizedBox(height: 32),
          
          Text('Seguridad y Operaciones',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: textColor)),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _buildSettingsField(
                  'PIN de Anulación de Pedidos', 
                  pinCtrl, 
                  Icons.lock_outline_rounded, 
                  isPassword: _obscurePin,
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePin ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: AppColors.green),
                    onPressed: () => setState(() => _obscurePin = !_obscurePin),
                  )
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await provider.updateConfig({'cancelPin': pinCtrl.text.trim()});
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN actualizado correctamente'), backgroundColor: AppColors.green));
                    } catch(e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.red));
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('GUARDAR', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
              )
            ],
          ),
          const SizedBox(height: 48),

          Text('Información del Negocio',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textColor)),
          const SizedBox(height: 16),
          Container(
            constraints: const BoxConstraints(maxWidth: 600),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor)),
            child: Column(
              children: [
                _buildSettingsField(
                    'Nombre del Negocio', nameCtrl, Icons.restaurant_rounded),
                const SizedBox(height: 24),
                _buildSettingsField(
                    'Dirección Física', addrCtrl, Icons.location_on_rounded),
                const SizedBox(height: 24),
                if (isMobile)
                  Column(
                    children: [
                      _buildSettingsField('Teléfono de Contacto', phoneCtrl,
                          Icons.phone_rounded),
                      const SizedBox(height: 24),
                      _buildSettingsField('Moneda (Símbolo)', curCtrl,
                          Icons.monetization_on_rounded),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                          child: _buildSettingsField('Teléfono de Contacto',
                              phoneCtrl, Icons.phone_rounded)),
                      const SizedBox(width: 24),
                      Expanded(
                          child: _buildSettingsField('Moneda (Símbolo)',
                              curCtrl, Icons.monetization_on_rounded)),
                    ],
                  ),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      try {
                        await provider.updateConfig({
                          'businessName': nameCtrl.text.trim(),
                          'address': addrCtrl.text.trim(),
                          'phone': phoneCtrl.text.trim(),
                          'currency': curCtrl.text.trim(),
                          'cancelPin': pinCtrl.text.trim(),
                        });
                        if (mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Configuración guardada exitosamente'),
                                  backgroundColor: AppColors.green));
                      } catch (e) {
                        if (mounted)
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: AppColors.red));
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Actualizar Información',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSettingsField(
      String label, TextEditingController controller, IconData icon, {bool isPassword = false, Widget? suffixIcon}) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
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
        TextField(
          controller: controller,
          obscureText: isPassword,
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: AppColors.green, size: 20),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: fieldColor,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.green, width: 2)),
          ),
        ),
      ],
    );
  }
}
