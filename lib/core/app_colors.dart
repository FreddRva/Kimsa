import 'package:flutter/material.dart';

/// Paleta de colores KIMSA - Pizza & Pasta (basada en Logo.png)
class AppColors {
  /// Rojo marca KIMSA (logo, alertas, ocupada)
  static const Color red = Color(0xFFE02F2F);
  static const Color redDark = Color(0xFFB82525);
  static const Color redLight = Color(0xFFF87272);

  // Nuevos colores para el rediseño del POS Mesero
  static const Color posBackgroundRed = Color(0xFFC7302B); // Fondo principal del POS
  static const Color posSidebarRed = Color(0xFFA62621); // Header y Sidebar del POS
  static const Color posButtonRed = Color(0xFFD33630); // Botones rojos
  static const Color posCardYellow = Color(0xFFFFCA28); // Tarjetas de productos

  /// Amarillo queso / texto "Pizza & Pasta" (esperando pago, acentos cálidos)
  static const Color yellow = Color(0xFFFFC94A);
  static const Color yellowDark = Color(0xFFE0A924);
  static const Color yellowLight = Color(0xFFFFE7A3);
  
  static const Color yellowOrange = Color(0xFFF59E0B);
  static const Color yellowOrangeDark = Color(0xFFD97706);

  /// Verde para acciones (confirmar, libre, botones principales)
  static const Color green = Color(0xFF16A34A);
  static const Color greenDark = Color(0xFF15803D);
  static const Color greenLight = Color(0xFFD1FAE5);

  /// Fondo claro general
  static const Color background = Color(0xFFFFF7F0);

  /// Encabezados oscuros elegantes
  static const Color headerDark = Color(0xFF1F2933);

  /// Blanco
  static const Color white = Color(0xFFFFFFFF);

  /// Gris oscuro (texto principal)
  static const Color darkGrey = Color(0xFF374151);

  /// Gris medio (texto secundario)
  static const Color grey = Color(0xFF6B7280);

  /// Gris claro (bordes, labels suaves)
  static const Color lightGrey = Color(0xFFE5E7EB);
}
