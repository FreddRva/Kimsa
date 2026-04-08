import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:kimsa/providers/order_provider.dart';
import 'package:kimsa/providers/theme_provider.dart';
import 'package:kimsa/data/models/order_model.dart';
import 'package:kimsa/core/app_colors.dart';

class DashboardView extends StatelessWidget {
  final bool isMobile;

  const DashboardView({super.key, required this.isMobile});

  @override
  Widget build(BuildContext context) {
    return Consumer<OrderProvider>(
      builder: (context, orderProvider, _) {
        final double revenue = orderProvider.todayRevenue;
        final int tickets = orderProvider.todayTicketsCount;
        final double avgTicket = orderProvider.todayAverageTicket;
        final int activeTables = orderProvider.activeOrders.length;
        final double lostRevenue = orderProvider.todayLostRevenue;
        final int cancelledCount = orderProvider.todayCancelledCount;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(isMobile ? 16 : 32, 24, isMobile ? 16 : 32, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // KPIs Section
              _buildKpiGrid(context, revenue, tickets, avgTicket, activeTables, isMobile),

              const SizedBox(height: 32),

              // Analytics Section (Charts & Tops)
              if (isMobile)
                Column(
                  children: [
                    _buildSalesChartSection(context, orderProvider, isMobile),
                    const SizedBox(height: 24),
                    _buildTopProductsSection(context, orderProvider, isMobile),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: _buildSalesChartSection(context, orderProvider, isMobile)),
                    const SizedBox(width: 24),
                    Expanded(flex: 1, child: _buildTopProductsSection(context, orderProvider, isMobile)),
                  ],
                ),

              const SizedBox(height: 32),

              // Activity Section
              _buildRecentOrdersSection(context, orderProvider, isMobile),

              const SizedBox(height: 32),

              // Cancellations Audit Section
              _buildRecentCancellationsSection(context, orderProvider, isMobile),
              
              const SizedBox(height: 40),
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


  Widget _buildRecentCancellationsSection(BuildContext context, OrderProvider provider, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.04) : Colors.white.withOpacity(0.8);
    final borderColor = isDark ? AppColors.red.withOpacity(0.12) : AppColors.red.withOpacity(0.1);
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    final recentCancellations = provider.cancelledOrders.take(5).toList();
    
    if (recentCancellations.isEmpty) return const SizedBox();

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: AppColors.red.withOpacity(isDark ? 0.05 : 0.02), blurRadius: 20, offset: const Offset(0, 8))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(32),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('AUDITORÍA DE ANULACIONES', style: TextStyle(color: AppColors.red, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
                        const SizedBox(height: 4),
                        Text('Últimos Pedidos Cancelados', style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                      ],
                    ),
                    Icon(Icons.warning_amber_rounded, color: AppColors.red.withOpacity(0.5)),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: DataTable(
                  horizontalMargin: 32,
                  columnSpacing: isMobile ? 30 : 60,
                  dataRowMaxHeight: 70,
                  columns: [
                    DataColumn(label: Text('MESA / CLIENTE', style: _headingStyle(textColor))),
                    DataColumn(label: Text('MOTIVO ANULACIÓN', style: _headingStyle(textColor))),
                    DataColumn(label: Text('FECHA/HORA', style: _headingStyle(textColor))),
                    DataColumn(label: Text('MONTO PERDIDO', style: _headingStyle(textColor))),
                  ],
                  rows: recentCancellations.map((o) {
                    final data = o.toJson();
                    return DataRow(cells: [
                      DataCell(
                        Text(o.isDelivery ? (o.customerName ?? 'Para Llevar') : 'MESA ${o.tableNumber}', 
                          style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 14))
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: AppColors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                          child: Text((data['cancelReason'] ?? 'SIN MOTIVO').toUpperCase(), 
                            style: const TextStyle(color: AppColors.red, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                        )
                      ),
                      DataCell(
                        Text(o.cancelledAt != null ? DateFormat('dd/MM HH:mm').format(o.cancelledAt!) : (o.createdAt != null ? DateFormat('dd/MM HH:mm').format(o.createdAt!) : '--:--'), 
                          style: TextStyle(color: textColor.withOpacity(0.3), fontSize: 11, fontWeight: FontWeight.bold))
                      ),
                      DataCell(
                        Text('S/ ${o.total.toStringAsFixed(2)}', 
                          style: TextStyle(color: textColor.withOpacity(0.6), fontWeight: FontWeight.w900, fontSize: 14, decoration: TextDecoration.lineThrough))
                      ),
                    ]);
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentOrdersSection(BuildContext context, OrderProvider provider, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.04) : Colors.white.withOpacity(0.8);
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05);
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    final recent = provider.paidOrders.reversed.take(10).toList();
    
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 25, offset: const Offset(0, 12))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(32),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ACTIVIDAD RECIENTE', style: TextStyle(color: AppColors.green, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
                        const SizedBox(height: 4),
                        Text('Últimas Transacciones', style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                      ],
                    ),
                    _buildHeaderAction(Icons.filter_list_rounded, textColor.withOpacity(0.4), () {}),
                  ],
                ),
              ),
              if (recent.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 48, color: AppColors.grey),
                        SizedBox(height: 16),
                        Text('No hay ventas registradas hoy', style: TextStyle(color: AppColors.grey, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: DataTable(
                    horizontalMargin: 32,
                    columnSpacing: isMobile ? 30 : 60,
                    dataRowMaxHeight: 70,
                    headingRowHeight: 50,
                    columns: [
                      DataColumn(label: Text('REFERENCIA', style: _headingStyle(textColor))),
                      DataColumn(label: Text('CLIENTE / MESA', style: _headingStyle(textColor))),
                      DataColumn(label: Text('MÉTODO', style: _headingStyle(textColor))),
                      DataColumn(label: Text('ESTADO', style: _headingStyle(textColor))),
                      DataColumn(label: Text('TOTAL', style: _headingStyle(textColor))),
                    ],
                    rows: recent.map((o) {
                      return DataRow(cells: [
                        DataCell(
                          Text('#${o.id.substring(math.max(0, o.id.length - 6)).toUpperCase()}', 
                            style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5))
                        ),
                        DataCell(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(o.isDelivery ? (o.customerName ?? 'Para Llevar') : 'Mesa ${o.tableNumber}', 
                                style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: 14)),
                              Text(o.paidAt != null ? DateFormat('HH:mm').format(o.paidAt!) : '--:--', 
                                style: TextStyle(color: textColor.withOpacity(0.3), fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          )
                        ),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(o.paymentMethod?.toUpperCase() ?? 'EFECTIVO', 
                              style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 10, fontWeight: FontWeight.w900)),
                          )
                        ),
                        DataCell(_buildStatusChip('COMPLETADO', AppColors.green)),
                        DataCell(
                          Text('S/ ${o.total.toStringAsFixed(2)}', 
                            style: const TextStyle(color: AppColors.green, fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: -0.5))
                        ),
                      ]);
                    }).toList(),
                  ),
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  TextStyle _headingStyle(Color textColor) => TextStyle(fontWeight: FontWeight.w900, color: textColor.withOpacity(0.2), fontSize: 10, letterSpacing: 1.5);

  Widget _buildStatusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _buildHeaderAction(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context, double revenue, int tickets, double avgTicket, int activeTables, bool isMobile) {
    if (isMobile) {
      return GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.1,
        children: [
          _buildKpiCard(context, 'VENTAS HOY', 'S/ ${revenue.toStringAsFixed(0)}', '+12%', Icons.payments_rounded, [const Color(0xFF00C853), const Color(0xFF004D1A)], true, isMobile),
          _buildKpiCard(context, 'PEDIDOS', '$tickets', '+5%', Icons.shopping_basket_rounded, [const Color(0xFF2196F3), const Color(0xFF004BA0)], true, isMobile),
          _buildKpiCard(context, 'PROMEDIO', 'S/ ${avgTicket.toStringAsFixed(0)}', '-2%', Icons.analytics_rounded, [const Color(0xFFFFAB00), const Color(0xFFC67100)], false, isMobile),
          _buildKpiCard(context, 'OCUPACIÓN', '$activeTables', 'Salón', Icons.table_restaurant_rounded, [const Color(0xFF7C4DFF), const Color(0xFF320b86)], true, isMobile),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: _buildKpiCard(context, 'VENTAS HOY', 'S/ ${revenue.toStringAsFixed(2)}', '+12.5% vs ayer', Icons.payments_rounded, [const Color(0xFF00C853), const Color(0xFF004D1A)], true, isMobile)),
        const SizedBox(width: 20),
        Expanded(child: _buildKpiCard(context, 'PEDIDOS COMPLETOS', '$tickets', '+5.2% vs ayer', Icons.shopping_basket_rounded, [const Color(0xFF2196F3), const Color(0xFF004BA0)], true, isMobile)),
        const SizedBox(width: 20),
        Expanded(child: _buildKpiCard(context, 'TICKET PROMEDIO', 'S/ ${avgTicket.toStringAsFixed(2)}', '-2.1% vs ayer', Icons.analytics_rounded, [const Color(0xFFFFAB00), const Color(0xFFC67100)], false, isMobile)),
        const SizedBox(width: 20),
        Expanded(child: _buildKpiCard(context, 'MESAS ACTIVAS', '$activeTables', 'Ocupación salón', Icons.table_restaurant_rounded, [const Color(0xFF7C4DFF), const Color(0xFF320b86)], true, isMobile)),
      ],
    );
  }

  Widget _buildKpiCard(BuildContext context, String title, String value, String subtitle, IconData icon, List<Color> gradientColors, bool isPositive, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.04) : Colors.white;
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05);
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 20, offset: const Offset(0, 10))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: gradientColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: gradientColors[0].withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Icon(icon, color: Colors.white, size: 18),
                    ),
                    if (!isMobile) _buildMiniTrendIndicator(isPositive),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: textColor.withOpacity(0.4), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                    const SizedBox(height: 4),
                    FittedBox(
                      child: Text(value, style: TextStyle(color: textColor, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -1)),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(isPositive ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 10, color: isPositive ? AppColors.green : AppColors.red),
                    const SizedBox(width: 4),
                    Text(subtitle, style: TextStyle(color: isPositive ? AppColors.green : AppColors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMiniTrendIndicator(bool isPositive) {
    return SizedBox(
      width: 40, height: 20,
      child: CustomPaint(
        painter: _TrendPainter(isPositive),
      ),
    );
  }

  Widget _buildSalesChartSection(BuildContext context, OrderProvider orderProvider, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.04) : Colors.white.withOpacity(0.8);
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05);
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      height: isMobile ? 320 : 420,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 25, offset: const Offset(0, 12))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('RENDIMIENTO SEMANAL', style: TextStyle(color: AppColors.green, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 2)),
                        const SizedBox(height: 4),
                        Text('Análisis de Ventas', style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_rounded, size: 12, color: textColor.withOpacity(0.5)),
                          const SizedBox(width: 8),
                          Text('Últimos 7 días', style: TextStyle(color: textColor.withOpacity(0.5), fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 48),
                Expanded(child: _buildWeeklySalesChart(orderProvider.paidOrders)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopProductsSection(BuildContext context, OrderProvider orderProvider, bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final cardColor = isDark ? Colors.white.withOpacity(0.04) : Colors.white.withOpacity(0.8);
    final borderColor = isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05);
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Container(
      height: isMobile ? 350 : 420,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 25, offset: const Offset(0, 12))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: DefaultTabController(
            length: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                  child: Text('TOP PRODUCTOS', style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                ),
                TabBar(
                  isScrollable: false,
                  indicatorColor: AppColors.green,
                  indicatorSize: TabBarIndicatorSize.label,
                  labelColor: AppColors.green,
                  unselectedLabelColor: textColor.withOpacity(0.3),
                  labelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1),
                  tabs: const [
                    Tab(text: 'HOY'),
                    Tab(text: 'HISTÓRICO'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildProductListView(context, orderProvider, borderColor, textColor, isDark, true),
                      _buildProductListView(context, orderProvider, borderColor, textColor, isDark, false),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductListView(BuildContext context, OrderProvider orderProvider, Color borderColor, Color textColor, bool isDark, bool onlyToday) {
    final now = DateTime.now();
    final List<OrderModel> sourceOrders = onlyToday 
      ? orderProvider.paidOrders.where((order) {
          if (order.paidAt == null) return false;
          return order.paidAt!.year == now.year &&
                 order.paidAt!.month == now.month &&
                 order.paidAt!.day == now.day;
        }).toList()
      : orderProvider.paidOrders;

    final itemCounts = <String, int>{};
    final itemRevenue = <String, double>{};

    for (OrderModel order in sourceOrders) {
      for (OrderItem item in order.items) {
        itemCounts[item.productName] = (itemCounts[item.productName] ?? 0) + item.quantity;
        itemRevenue[item.productName] = (itemRevenue[item.productName] ?? 0) + item.totalItemPrice;
      }
    }

    if (itemCounts.isEmpty) {
      return Center(
          child: Text(onlyToday ? 'Sin ventas hoy' : 'Sin ventas registradas',
              style: const TextStyle(color: AppColors.grey, fontSize: 11)));
    }

    final sortedItems = itemCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final displayCount = sortedItems.length > 10 ? 10 : sortedItems.length;

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: displayCount,
      separatorBuilder: (_, __) => Divider(height: 1, color: borderColor.withOpacity(0.5)),
      itemBuilder: (context, index) {
        final entry = sortedItems[index];
        final revenue = itemRevenue[entry.key] ?? 0.0;
        return ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
          leading: CircleAvatar(
            radius: 10,
            backgroundColor: isDark ? Colors.white10 : AppColors.background,
            child: Text('${index + 1}',
                style: TextStyle(color: textColor, fontSize: 9, fontWeight: FontWeight.bold)),
          ),
          title: Text(entry.key.toUpperCase(),
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  color: textColor,
                  letterSpacing: 0.5)),
          subtitle: Text('${entry.value} UNIDADES',
              style: const TextStyle(color: AppColors.grey, fontSize: 8, fontWeight: FontWeight.bold)),
          trailing: Text('S/ ${revenue.toStringAsFixed(1)}',
              style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                  color: AppColors.green)),
        );
      },
    );
  }
}

class _TrendPainter extends CustomPainter {
  final bool isPositive;
  _TrendPainter(this.isPositive);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isPositive ? AppColors.green : AppColors.red
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (isPositive) {
      path.moveTo(0, size.height);
      path.lineTo(size.width * 0.3, size.height * 0.7);
      path.lineTo(size.width * 0.6, size.height * 0.8);
      path.lineTo(size.width, 0);
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width * 0.3, size.height * 0.3);
      path.lineTo(size.width * 0.6, size.height * 0.2);
      path.lineTo(size.width, size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
