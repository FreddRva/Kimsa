import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../core/app_colors.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  
  bool _obscurePassword = true;
  bool _isHoveringLogo = false;

  late AnimationController _bgController;
  late AnimationController _entranceController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeIn),
    );

    _scaleAnim = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.elasticOut),
    );

    _entranceController.forward();
  }

  @override
  void dispose() {
    _bgController.dispose();
    _entranceController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _onLogin() async {
    if (!_formKey.currentState!.validate()) return;
    
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isLoading) return;

    final error = await authProvider.login(
      _emailController.text.trim(),
      _passwordController.text,
    );

    if (!mounted) return;

    if (error == null) {
      final role = authProvider.currentRole;
      String nextRoute = '/home';
      switch (role.toLowerCase()) {
        case 'waiter': case 'mozo': nextRoute = '/waiter'; break;
        case 'kitchen': case 'cocina': nextRoute = '/kitchen'; break;
        case 'cashier': case 'cajero': nextRoute = '/cashier'; break;
        case 'admin': nextRoute = '/admin'; break;
      }
      Navigator.of(context).pushReplacementNamed(nextRoute);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF030303),
      body: Stack(
        children: [
          // 1. Dynamic Mesh Gradient Background
          _buildMeshBackground(),

          // 3. Main Glass Content
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: ScaleTransition(
                  scale: _scaleAnim,
                  child: _buildLuxuryCard(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeshBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Stack(
          children: [
            // Deep Red Pulse
            Positioned(
              top: -150 + (100 * _bgController.value),
              left: -100 + (200 * (1 - _bgController.value)),
              child: _buildBlurCircle(500, AppColors.red.withOpacity(0.25)),
            ),
            // Amber Pulse
            Positioned(
              bottom: -200 + (150 * (1 - _bgController.value)),
              right: -150 + (250 * _bgController.value),
              child: _buildBlurCircle(600, AppColors.yellowOrange.withOpacity(0.12)),
            ),
            // Extra subtle violet accent for "Premium" look
            Positioned(
              top: 100 + (100 * _bgController.value),
              right: 100 + (100 * (1 - _bgController.value)),
              child: _buildBlurCircle(300, Colors.indigo.withOpacity(0.1)),
            ),
            // Darkness overlay
            Container(color: Colors.black.withOpacity(0.5)),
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
          BoxShadow(
            color: color,
            blurRadius: 100,
            spreadRadius: 50,
          ),
        ],
      ),
    );
  }

  Widget _buildLuxuryCard() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(48),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
        child: Container(
          width: 450,
          padding: const EdgeInsets.all(48),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.02),
            borderRadius: BorderRadius.circular(48),
            border: Border.all(
              color: Colors.white.withOpacity(0.08),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 40,
                offset: const Offset(0, 20),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Floating Logo with Mouse Interaction
                MouseRegion(
                  onEnter: (_) => setState(() => _isHoveringLogo = true),
                  onExit: (_) => setState(() => _isHoveringLogo = false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    transform: Matrix4.identity()
                      ..translate(0.0, _isHoveringLogo ? -10.0 : 0.0)
                      ..scale(_isHoveringLogo ? 1.05 : 1.0),
                    child: Image.asset('assets/images/Logo.png', height: 120),
                  ),
                ),
                const SizedBox(height: 32),
                
                // Typography Title
                Text(
                  'K I M S A',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900, 
                    letterSpacing: 16,
                    shadows: [
                      Shadow(color: AppColors.red.withOpacity(0.5), blurRadius: 20)
                    ],
                  ),
                ),
                Text(
                  'SISTEMA DE GESTIÓN DE OTRO NIVEL',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 56),

                // Inputs
                _buildLuxuryInput(
                  controller: _emailController,
                  hint: 'Correo Electrónico',
                  icon: Icons.alternate_email_rounded,
                  focusNode: _emailFocusNode,
                ),
                const SizedBox(height: 24),
                _buildLuxuryInput(
                  controller: _passwordController,
                  hint: 'Contraseña',
                  icon: Icons.lock_outline_rounded,
                  focusNode: _passwordFocusNode,
                  isPassword: true,
                ),
                
                const SizedBox(height: 48),

                // Button
                _buildGoldButton(),
                
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLuxuryInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required FocusNode focusNode,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          obscureText: isPassword && _obscurePassword,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: InputDecoration(
            hintText: hint.toUpperCase(),
            hintStyle: TextStyle(
              color: Colors.white.withOpacity(0.2),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            ),
            prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.4), size: 18),
            suffixIcon: isPassword ? IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: Colors.white.withOpacity(0.2),
                size: 18,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ) : null,
            filled: true,
            fillColor: Colors.white.withOpacity(0.02),
            contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.05)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: const BorderSide(color: AppColors.red, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
          ),
          validator: (value) => (value == null || value.isEmpty) ? 'REQUERIDO' : null,
        ),
      ],
    );
  }

  Widget _buildGoldButton() {
    final isLoading = context.watch<AuthProvider>().isLoading;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: isLoading ? null : _onLogin,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: double.infinity,
          height: 64,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.red,
                Color(0xFF8B0000),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.red.withOpacity(0.3),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text(
                    'INICIAR SESIÓN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
