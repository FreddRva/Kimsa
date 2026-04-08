/// Servicio de autenticación (mock para desarrollo).
/// Más adelante conectar con backend/API real.
class AuthService {
  static final AuthService _instance = AuthService._();
  factory AuthService() => _instance;

  AuthService._();

  /// Credenciales de prueba para desarrollo
  static const _testUsers = {
    'admin@kimsa.com': '1234',
    'mozo@kimsa.com': '1234',
    'cocina@kimsa.com': '1234',
    'cajero@kimsa.com': '1234',
  };

  String? _currentUser;
  String? get currentUser => _currentUser;

  bool get isLoggedIn => _currentUser != null;

  /// Inicia sesión. Retorna true si es exitoso.
  Future<AuthResult> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 600));

    final emailClean = email.trim().toLowerCase();
    if (emailClean.isEmpty) {
      return AuthResult.failure('Ingresa tu usuario o email');
    }
    if (password.isEmpty) {
      return AuthResult.failure('Ingresa tu contraseña');
    }
    if (password.length < 4) {
      return AuthResult.failure(
          'La contraseña debe tener al menos 4 caracteres');
    }

    final validPassword = _testUsers[emailClean];
    if (validPassword != null && validPassword == password) {
      _currentUser = emailClean;
      return AuthResult.success(emailClean);
    }

    return AuthResult.failure('Usuario o contraseña incorrectos');
  }

  void logout() {
    _currentUser = null;
  }
}

class AuthResult {
  final bool success;
  final String? userEmail;
  final String? errorMessage;

  AuthResult._({required this.success, this.userEmail, this.errorMessage});

  factory AuthResult.success(String email) =>
      AuthResult._(success: true, userEmail: email);

  factory AuthResult.failure(String message) =>
      AuthResult._(success: false, errorMessage: message);
}
