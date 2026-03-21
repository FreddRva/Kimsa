import 'dart:typed_data';
import 'dart:ui';
import 'dart:math' as math;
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
import 'admin/views/dashboard_view.dart';
import 'admin/views/menu_view.dart';
import 'admin/views/category_view.dart';
import 'admin/views/table_view.dart';
import 'admin/views/employee_view.dart';
import 'admin/views/settings_view.dart';
import 'admin/views/kitchen_distribution_view.dart';

/// Pantalla de Administración (Dashboard & Configuración) - SaaS Premium
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  bool _obscurePin = true;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat();
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final bool isMobile = constraints.maxWidth < 1100;
      final bool isDark = context.watch<ThemeProvider>().isDarkMode('admin');
      final bgColor = isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF3F4F6);

      return Scaffold(
        key: _scaffoldKey,
        backgroundColor: bgColor,
        extendBodyBehindAppBar: true,
        drawer: isMobile
            ? Drawer(
                backgroundColor: Colors.transparent,
                elevation: 0,
                child: _buildSidebar(isMobile: true),
              )
            : null,
        body: Stack(
          children: [
            // Base Background & Animations
            _buildThemedBackground(isDark),
            
            Row(
              children: [
                // Sidebar (Solo en Desktop)
                if (!isMobile) _buildSidebar(isMobile: false),
    
                // Área de Contenido Principal
                Expanded(
                  child: Column(
                    children: [
                      _buildTopHeader(isMobile),
                      Expanded(
                        child: _buildMainContent(isMobile),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  // --- ELEMENTOS ESTRUCTURALES ---

  Widget _buildSidebar({required bool isMobile}) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final sidebarBg = isDark ? const Color(0xFF0A0A0A).withOpacity(0.8) : Colors.white.withOpacity(0.85);
    final borderColor = isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05);

    return Container(
      width: isMobile ? 280 : 260,
      height: double.infinity,
      decoration: BoxDecoration(
        color: sidebarBg,
        border: Border(right: BorderSide(color: borderColor, width: 1)),
        boxShadow: [
          if (!isMobile) BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 30, offset: const Offset(5, 0))
        ],
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: SafeArea(
          child: Column(
            children: [
              _buildBranding(isMobile),
              const SizedBox(height: 12),
              
              // Search Simulation (Visual decor)
              if (!isMobile) Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, size: 16, color: (isDark ? Colors.white : AppColors.headerDark).withOpacity(0.3)),
                      const SizedBox(width: 8),
                      Text('BUSCAR...', style: TextStyle(fontSize: 10, color: (isDark ? Colors.white : AppColors.headerDark).withOpacity(0.2), fontWeight: FontWeight.bold, letterSpacing: 1)),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 8),

              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.zero,
                  children: [
                    _buildNavSection('PRINCIPAL', isDark),
                    _buildNavItem(0, Icons.dashboard_customize_rounded, 'Overview', isMobile),
                    _buildNavItem(1, Icons.restaurant_menu_rounded, 'Menú & Productos', isMobile),
                    _buildNavItem(2, Icons.collections_bookmark_rounded, 'Categorías', isMobile),
                    
                    const SizedBox(height: 16),
                    _buildNavSection('OPERACIONES', isDark),
                    _buildNavItem(3, Icons.table_bar_rounded, 'Gestión de Mesas', isMobile),
                    _buildNavItem(5, Icons.lan_rounded, 'Distribución Estaciones', isMobile),
                    
                    const SizedBox(height: 16),
                    _buildNavSection('SISTEMA', isDark),
                    _buildNavItem(4, Icons.badge_rounded, 'Equipo / Personal', isMobile),
                    _buildNavItem(6, Icons.tune_rounded, 'Configuración', isMobile),
                    
                    const SizedBox(height: 40),
                  ],
                ),
              ),

              // Bottom User Quick Info
              if (!isMobile) _buildSidebarUserCard(isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavSection(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 16, 24, 8),
      child: Text(
        title, 
        style: TextStyle(
          color: (isDark ? Colors.white : AppColors.headerDark).withOpacity(0.2),
          fontSize: 9, 
          fontWeight: FontWeight.w900, 
          letterSpacing: 2
        )
      ),
    );
  }

  Widget _buildSidebarUserCard(bool isDark) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppColors.green, Color(0xFF0E7A0D)])),
            child: const Icon(Icons.person_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Administrador', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                Text('VER PERFIL', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w900, fontSize: 8, letterSpacing: 0.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBranding(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    
    return Container(
      height: 90,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.green, Color(0xFF004D1A)],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: AppColors.green.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 4))
              ],
            ),
            child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 16),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('KIMSA', style: TextStyle(color: textColor, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 4)),
              Text('PORTAL ADMIN', style: TextStyle(color: textColor.withOpacity(0.3), fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2)),
            ],
          ),
          if (isMobile) const Spacer(),
          if (isMobile)
            IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close_rounded, color: textColor.withOpacity(0.2)))
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String title, bool isMobile) {
    final isSelected = _selectedIndex == index;
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final textColor = isDark ? Colors.white : AppColors.headerDark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isSelected ? (isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.04)) : Colors.transparent,
          boxShadow: isSelected && isDark ? [
            BoxShadow(color: AppColors.green.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 4))
          ] : [],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            setState(() => _selectedIndex = index);
            if (isMobile) Navigator.pop(context);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                // Icon indicator
                AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.green : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: isSelected ? [BoxShadow(color: AppColors.green.withOpacity(0.4), blurRadius: 10)] : [],
                  ),
                  child: Icon(icon, color: isSelected ? Colors.white : textColor.withOpacity(0.4), size: 18),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(title,
                      style: TextStyle(
                        color: isSelected ? textColor : textColor.withOpacity(0.5),
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 13,
                        letterSpacing: 0.3,
                      )),
                ),
                if (isSelected)
                  Container(
                    width: 4, height: 4,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.green),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader(bool isMobile) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    final textColor = isDark ? Colors.white : AppColors.headerDark;
    final headerBg = isDark ? Colors.black.withOpacity(0.3) : Colors.white.withOpacity(0.6);

    return Container(
      height: 85,
      padding: EdgeInsets.fromLTRB(isMobile ? 12 : 32, 10, 32, 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: headerBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.05), blurRadius: 15, offset: const Offset(0, 6))
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: Row(
              children: [
                if (isMobile) ...[
                  IconButton(
                    icon: Icon(Icons.menu_rounded, color: textColor),
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                  const SizedBox(width: 8),
                ],
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CORE PANEL', style: TextStyle(color: AppColors.green, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    Text(_getScreenTitle().toUpperCase(),
                        style: TextStyle(
                            color: textColor,
                            fontSize: isMobile ? 13 : 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: isMobile ? 1 : 2)),
                  ],
                ),
                const Spacer(),
                
                // Active Actions
                Row(
                  children: [
                    _buildHeaderAction(
                      isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                      isDark ? Colors.orange : Colors.indigoAccent,
                      () => context.read<ThemeProvider>().toggleTheme('admin', !isDark)
                    ),
                    const SizedBox(width: 12),
                    _buildHeaderAction(Icons.notifications_none_rounded, textColor.withOpacity(0.4), () {}),
                    const SizedBox(width: 16),
                    
                    // User Menu
                    PopupMenuButton<String>(
                      offset: const Offset(0, 50),
                      color: isDark ? const Color(0xFF151515) : Colors.white,
                      elevation: 10,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.08))),
                      onSelected: (value) async {
                        if (value == 'logout') {
                          await context.read<AuthProvider>().logout();
                          if (mounted) Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
                        }
                      },
                      itemBuilder: (ctx) => [
                        PopupMenuItem(
                          value: 'profile',
                          child: Row(
                            children: [
                              Icon(Icons.person_outline, size: 18, color: textColor),
                              const SizedBox(width: 12),
                              Text('Mi Perfil', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        const PopupMenuDivider(),
                        const PopupMenuItem(
                          value: 'logout',
                          child: Row(
                            children: [
                              const Icon(Icons.logout_rounded, color: AppColors.red, size: 18),
                              const SizedBox(width: 12),
                              const Text('Cerrar Sesión', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.03),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.green,
                              child: Text('A', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                            ),
                            if (!isMobile) ...[
                              const SizedBox(width: 12),
                              Icon(Icons.keyboard_arrow_down_rounded, color: textColor.withOpacity(0.3), size: 18),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderAction(IconData icon, Color color, VoidCallback onTap) {
    final isDark = context.watch<ThemeProvider>().isDarkMode('admin');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.03),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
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
        return 'Distribución de Estaciones';
      case 6:
        return 'Configuración de Sistema';
      default:
        return 'Dashboard';
    }
  }

  // --- VISTAS INTERNAS ---

  Widget _buildMainContent(bool isMobile) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.02, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: _getScreenView(isMobile),
    );
  }

  Widget _getScreenView(bool isMobile) {
    // Unique key for each view to trigger AnimatedSwitcher
    switch (_selectedIndex) {
      case 0:
        return DashboardView(key: const ValueKey('view0'), isMobile: isMobile);
      case 1:
        return MenuView(key: const ValueKey('view1'), isMobile: isMobile);
      case 2:
        return CategoryView(key: const ValueKey('view2'), isMobile: isMobile);
      case 3:
        return TableView(key: const ValueKey('view3'), isMobile: isMobile);
      case 4:
        return EmployeeView(key: const ValueKey('view4'), isMobile: isMobile);
      case 5:
        return KitchenDistributionView(key: const ValueKey('view5'), isMobile: isMobile);
      case 6:
        return SettingsView(key: const ValueKey('view6'), isMobile: isMobile);
      default:
        return DashboardView(key: const ValueKey('view0'), isMobile: isMobile);
    }
  }

  Widget _buildLogoutItem(bool isMobile) {
    return InkWell(
      onTap: () async {
        await context.read<AuthProvider>().logout();
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Row(
          children: [
            const Icon(Icons.logout_rounded, color: AppColors.red, size: 22),
            const SizedBox(width: 16),
            const Text('Cerrar Sesión',
                style: TextStyle(
                  color: AppColors.red,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildThemedBackground(bool isDark) {
    if (isDark) return _buildAnimatedBackground();
    
    // Light mode refined background
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        gradient: LinearGradient(
          colors: [Color(0xFFF1F5F9), Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -100, right: -100,
            child: Container(
              width: 400, height: 400,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.green.withOpacity(0.03)),
            ),
          ),
          Positioned(
            bottom: -50, left: -50,
            child: Container(
              width: 300, height: 300,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.blue.withOpacity(0.02)),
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
            // Deep Black Base
            Container(decoration: const BoxDecoration(color: Color(0xFF020202))),
            
            // Subtle Nebula Glows
            Positioned(
              top: -200, left: -200,
              child: _buildNebulaOrb(500, AppColors.green.withOpacity(0.08)),
            ),
            Positioned(
              bottom: -100, right: -100,
              child: _buildNebulaOrb(600, Colors.indigo.withOpacity(0.05)),
            ),
            
            // Slow Moving Light Particles
            _buildMovingOrb(
              alignment: Alignment(-0.8, -0.4 + 0.1 * math.sin(_bgController.value * 2 * math.pi)),
              color: AppColors.green.withOpacity(0.03),
              size: 400,
            ),
            _buildMovingOrb(
              alignment: Alignment(0.7, 0.5 + 0.12 * math.cos(_bgController.value * 2 * math.pi)),
              color: Colors.indigoAccent.withOpacity(0.03),
              size: 500,
            ),
          ],
        );
      },
    );
  }

  Widget _buildNebulaOrb(double size, Color color) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withOpacity(0)],
          stops: const [0.3, 1.0],
        ),
      ),
    );
  }

  Widget _buildMovingOrb({required Alignment alignment, required Color color, required double size}) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size, height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withOpacity(0)],
            stops: const [0.2, 1.0],
          ),
        ),
      ),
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
