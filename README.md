# Kimsa - Restaurante App

Aplicación Flutter para la gestión de pedidos en restaurantes.

## 🚀 Guía de Configuración para Desarrolladores

Si acabas de clonar este repositorio, sigue estos pasos para que el proyecto funcione:

### 1. Obtener Secretos (Ignorados por Seguridad)
Por razones de seguridad, las claves de Firebase NO están en GitHub. Debes solicitarlas al administrador o descargarlas de la consola de Firebase:
- Descarga `google-services.json` y colócalo en: `android/app/`
- Descarga `GoogleService-Info.plist` y colócalo en: `ios/Runner/`

### 2. Instalar Dependencias
Ejecuta el siguiente comando en la raíz del proyecto para descargar todas las librerías necesarias:
```powershell
flutter pub get
```

### 3. Ejecutar el Proyecto
```powershell
flutter run
```

---

## Estructura del Proyecto
- `lib/providers/`: Lógica de negocio y manejo de temas (colores).
- `lib/screens/`: Interfaces de usuario.
- `lib/services/`: Conexiones externas (Firebase, Cloudinary, etc.).
