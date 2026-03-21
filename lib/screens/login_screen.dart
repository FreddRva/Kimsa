import 'dart:ui';
import 'dart:math' as math;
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
  
  bool _obscurePassword = true;
  bool _isHoveringLogo = false;

  late AnimationController _bgController;
  late AnimationController _entranceController;
  
  // Staggered animations
  late Animation<double> _logoFade;
  late Animation<Offset> _logoSlide;
  late Animation<double> _formFade;
  late Animation<double> _formScale;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _logoFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    );

    _logoSlide = Tween<Offset>(
      begin: const Offset(0, -0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
    ));

    _formFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.4, 0.9, curve: Curves.easeIn),
    );

    _formScale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.4, 1.0, curve: Curves.elasticOut),
      ),
    );

    _entranceController.forward();
  }

  @override
  void dispose() {
    _bgController.dispose();
    _entranceController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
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
      if (role.toLowerCase() == 'kitchen' || role.toLowerCase() == 'cocina') {
        _showErrorSnackBar('ESTE ROL YA NO ESTÁ ACTUADO EN EL SISTEMA');
        await authProvider.logout();
        return;
      }

      String nextRoute = '/home';
      switch (role.toLowerCase()) {
        case 'waiter': case 'mozo': nextRoute = '/waiter'; break;
        case 'cashier': case 'cajero': nextRoute = '/cashier'; break;
        case 'admin': nextRoute = '/admin'; break;
      }
      Navigator.of(context).pushReplacementNamed(nextRoute);
    } else {
      _showErrorSnackBar(error);
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
        backgroundColor: Colors.redAccent.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Dynamic Deep Space Background
          _buildSpaceBackground(),
          
          // 2. Animated Particles
          _buildFloatingParticles(),

          // 3. Central Login Panel
          Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildAnimatedHeader(),
                  const SizedBox(height: 48),
                  _buildLuxuryForm(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpaceBackground() {
    return AnimatedBuilder(
      animation: _bgController,
      builder: (context, child) {
        return Stack(
          children: [
            // Deep Nebula
            Container(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.5,
                  colors: [
                    Color(0xFF0D0202),
                    Colors.black,
                  ],
                ),
              ),
            ),
            // Moving Light Orbs
            _buildLightOrb(
              1.0 + 0.2 * math.sin(_bgController.value * 2 * math.pi),
              Alignment(-0.8, -0.5 + 0.3 * math.cos(_bgController.value * 2 * math.pi)),
              AppColors.red.withOpacity(0.15),
              600,
            ),
            _buildLightOrb(
              1.0 + 0.2 * math.cos(_bgController.value * 2 * math.pi),
              Alignment(0.8, 0.5 + 0.3 * math.sin(_bgController.value * 2 * math.pi)),
              const Color(0xFF8B0000).withOpacity(0.1),
              800,
            ),
          ],
        );
      },
    );
  }

  Widget _buildLightOrb(double scale, Alignment alignment, Color color, double size) {
    return Align(
      alignment: alignment,
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color, color.withOpacity(0)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingParticles() {
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _ParticlePainter(_bgController.value),
        ),
      ),
    );
  }

  Widget _buildAnimatedHeader() {
    return FadeTransition(
      opacity: _logoFade,
      child: SlideTransition(
        position: _logoSlide,
        child: Column(
          children: [
            MouseRegion(
              onEnter: (_) => setState(() => _isHoveringLogo = true),
              onExit: (_) => setState(() => _isHoveringLogo = false),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                curve: Curves.elasticOut,
                transform: Matrix4.identity()
                  ..scale(_isHoveringLogo ? 1.1 : 1.0)
                  ..rotateZ(_isHoveringLogo ? 0.05 : 0.0),
                child: Hero(
                  tag: 'app_logo',
                  child: Image.asset('assets/images/Logo.png', height: 160),
                ),
              ),
            ),
            const SizedBox(height: 24),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Colors.white, Color(0xFFFFD700), Colors.white],
                stops: [0.0, 0.5, 1.0],
              ).createShader(bounds),
              child: const Text(
                'K I M S A',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 20,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'EXPERIENCIA GASTRONÓMICA ELITE',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLuxuryForm() {
    return FadeTransition(
      opacity: _formFade,
      child: ScaleTransition(
        scale: _formScale,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(40),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
            child: Container(
              width: 420,
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(40),
                border: Border.all(
                  color: Colors.white.withOpacity(0.12),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.4),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildNeoInput(
                      controller: _emailController,
                      hint: 'CORREO ELECTRÓNICO',
                      icon: Icons.alternate_email_rounded,
                    ),
                    const SizedBox(height: 24),
                    _buildNeoInput(
                      controller: _passwordController,
                      hint: 'CONTRASEÑA',
                      icon: Icons.lock_outline_rounded,
                      isPassword: true,
                    ),
                    const SizedBox(height: 48),
                    _buildPremiumButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNeoInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword && _obscurePassword,
        style: const TextStyle(color: Colors.white, fontSize: 16, letterSpacing: 1),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.white.withOpacity(0.2),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 2,
          ),
          prefixIcon: Icon(icon, color: AppColors.red.withOpacity(0.8), size: 20),
          suffixIcon: isPassword ? IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: Colors.white.withOpacity(0.2),
              size: 20,
            ),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ) : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
        ),
        validator: (value) => (value == null || value.isEmpty) ? 'CAMPO REQUERIDO' : null,
      ),
    );
  }

  Widget _buildPremiumButton() {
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
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [AppColors.red, Color(0xFF6E0000)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.red.withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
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
                    'ACCEDER AL SISTEMA',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final double progress;
  _ParticlePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.15);
    final rand = math.Random(42);
    
    for (int i = 0; i < 50; i++) {
      final xBase = rand.nextDouble() * size.width;
      final yBase = rand.nextDouble() * size.height;
      final speed = rand.nextDouble() * 50 + 20;
      
      final y = (yBase - (progress * speed)) % size.height;
      final s = rand.nextDouble() * 2 + 0.5;
      
      canvas.drawCircle(Offset(xBase, y), s, paint);
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) => true;
}

