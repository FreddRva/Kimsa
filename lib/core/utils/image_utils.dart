class ImageUtils {
  /// Transforma una URL de Cloudinary para optimización automática.
  /// Agrega:
  /// - f_auto: Formato automático (WebP si el navegador/dispositivo lo soporta)
  /// - q_auto: Calidad automática (Compresión sin pérdida visual)
  /// - w_500: Redimensiona a 500px de ancho (Suficiente para el app móvil/desktop)
  static String getOptimizedUrl(String url, {int width = 500}) {
    if (!url.contains('cloudinary.com')) return url;
    
    // Si ya tiene parámetros de transformación, no los duplicamos
    if (url.contains('/upload/f_auto,q_auto')) return url;

    try {
      // Intentamos insertar las transformaciones justo después de '/upload/'
      return url.replaceFirst('/upload/', '/upload/f_auto,q_auto,w_$width/');
    } catch (e) {
      return url;
    }
  }
}
