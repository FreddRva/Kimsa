import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/app_colors.dart';
import 'screens/login_screen.dart';
import 'screens/waiter/waiter_view.dart';
import 'screens/cashier/cashier_view.dart';
import 'screens/admin/admin_view.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'firebase_options.dart';
import 'core/config/app_config.dart';

// Providers
import 'providers/auth_provider.dart';
import 'providers/order_provider.dart';
import 'providers/product_provider.dart';
import 'providers/category_provider.dart';
import 'providers/table_provider.dart';
import 'providers/user_provider.dart';
import 'providers/config_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/connectivity_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es', null);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Registrar handler de background real (definido en notification_provider.dart)
  // para que Android sepa despertar la app si está cerrada
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => TableProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => ConfigProvider()),
        ChangeNotifierProvider(create: (_) => ConnectivityProvider()),
        // NotificationProvider explícito en root de main para asegurar q su constructor y _init corran
        ChangeNotifierProvider(create: (_) => NotificationProvider(), lazy: false),
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          create: (ctx) => Provider.of<NotificationProvider>(ctx, listen: false),
          update: (_, auth, notifications) {
            if (auth.isAuthenticated && auth.firebaseUser != null) {
              notifications?.saveTokenForUser(auth.firebaseUser!.uid);
              notifications?.subscribeToRoleTopic(auth.currentRole);
            }
            return notifications!;
          },
        ),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const KimsaApp(),
    ),
  );
}

class KimsaApp extends StatelessWidget {
  const KimsaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<ThemeProvider>();
    final authProv = context.watch<AuthProvider>();
    
    // Determinar el rol actual para aplicar su tema
    String currentRole = 'admin'; // Default
    if (authProv.currentUserData != null) {
      currentRole = authProv.currentUserData!.role;
    }

    return MaterialApp(
      title: 'Kimsa - Pizza & Pasta',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: scaffoldMessengerKey,
      themeMode: themeProv.getThemeMode(currentRole),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.green),
        scaffoldBackgroundColor: AppColors.background,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.green,
          brightness: Brightness.dark,
          surface: const Color(0xFF1F2933),
        ),
        scaffoldBackgroundColor: const Color(0xFF111827),
        useMaterial3: true,
        cardTheme: const CardThemeData(color: Color(0xFF1F2933)),
        dividerTheme: DividerThemeData(color: Colors.white.withOpacity(0.05)),
      ),
      home: const AuthWrapper(),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/waiter': (context) => const WaiterView(),
        '/cashier': (context) => const CashierView(),
        '/admin': (context) => const AdminView(),
      },
    );
  }
}

/// Widget raíz que decide qué pantalla mostrar según el estado de sesión de Firebase
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // En espera de que Firebase confirme sesión
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.green),
            ),
          );
        }

        // Si hay una sesión activa en el caché del celular
        if (snapshot.hasData && snapshot.data != null) {
          // El usuario existe, ahora usamos el AuthProvider para saber su rol y redirigirlo.
          return Consumer<AuthProvider>(
            builder: (context, auth, _) {
              if (auth.isLoading || auth.currentUserData == null) {
                 return const Scaffold(
                   backgroundColor: AppColors.background,
                   body: Center(
                     child: CircularProgressIndicator(color: AppColors.green),
                   ),
                 );
              }

              final role = auth.currentRole;
              if (role == 'kitchen') {
                // Cerrar sesión silenciosamente si era un usuario de cocina viejo
                auth.logout();
                return const LoginScreen();
              }

              switch (role) {
                case 'admin':
                  return const AdminView();
                case 'waiter':
                  return const WaiterView();
                case 'cashier':
                  return const CashierView();
                default:
                  return const LoginScreen();
              }
            },
          );
        }

        // Si Firebase dice que no hay sesión, muéstrale el Login tradicional
        return const LoginScreen();
      },
    );
  }
}
