import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/app_colors.dart';
import 'screens/login_screen.dart';
import 'screens/waiter_screen.dart';
import 'screens/cashier_screen.dart';
import 'screens/kitchen_screen.dart';
import 'screens/home_screen.dart';
import 'screens/config_screen.dart';
import 'screens/admin_screen.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'firebase_options.dart';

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

// Background message handler (debe ser top-level, definido en notification_provider.dart)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase ya está inicializado en este punto
  debugPrint("Background message handled in main: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es', null);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Registrar handler de background antes de runApp
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // INICIALIZACIÓN FORZOSA DE FCM TOKEN AL ARRANCAR (Evita error de Android/Providers)
  try {
    debugPrint('FCM: 🚀 Solicitando permisos y token de Firebase de manera global...');
    final fcm = FirebaseMessaging.instance;
    await fcm.requestPermission(alert: true, badge: true, sound: true);
    
    String? token;
    if (kIsWeb) {
      token = await fcm.getToken(vapidKey: 'BHaX3oG1aEDvVulijOZyxYa1txgXhqanCg_CO4ze7zPC5Farv0h2zq1xTuVFM4G2y5OPgD9BdmURZ2kSUqiYDms');
    } else {
      token = await fcm.getToken();
    }
    debugPrint('FCM: 🚀 Token obtenido satisfactoriamente: $token');
    
    // Si ya había alguien con sesión abierta al abrir la app, guardárselo de inmediato
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && token != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'fcmToken': token,
        'lastTokenUpdate': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('FCM: 🚀 Guardo el token global detectando al usuario ${user.email}');
    }

    fcm.onTokenRefresh.listen((newToken) async {
      debugPrint('FCM Token renovado globalmente: $newToken');
      final u = FirebaseAuth.instance.currentUser;
      if (u != null) {
         await FirebaseFirestore.instance.collection('users').doc(u.uid).set({'fcmToken': newToken}, SetOptions(merge: true));
      }
    });
  } catch(e) {
    debugPrint('FCM: ❌ Error grave obteniendo token global: $e');
  }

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
      child: const KismaApp(),
    ),
  );
}

class KismaApp extends StatelessWidget {
  const KismaApp({super.key});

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
      title: 'KIMSA - Pizza & Pasta',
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
      onGenerateRoute: (settings) {
        if (settings.name == '/home') {
          final email = settings.arguments as String? ?? 'Invitado';
          return MaterialPageRoute(builder: (_) => HomeScreen(userEmail: email));
        }
        return null;
      },
      routes: {
        '/login': (_) => const LoginScreen(),
        '/waiter': (_) => const WaiterScreen(),
        '/cashier': (_) => const CashierScreen(),
        '/kitchen': (_) => const KitchenScreen(),
        '/config': (_) => const ConfigScreen(),
        '/admin': (_) => const AdminScreen(),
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
              switch (role) {
                case 'admin':
                  return const AdminScreen();
                case 'waiter':
                  return const WaiterScreen();
                case 'kitchen':
                  return const KitchenScreen();
                case 'cashier':
                  return const CashierScreen();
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
