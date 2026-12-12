import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../../data/repositories/auth_repository.dart';
import '../sesion/sesion_viewmodel.dart';

/// ViewModel del login: estado de la pantalla (cargando, error) y la acción de ingresar.
/// No importa nada de Flutter widgets: se puede probar sin pantalla.
class LoginViewModel extends ChangeNotifier {
  LoginViewModel({required this._auth, required this._sesion});

  final AuthRepository _auth;
  final SesionViewModel _sesion;

  bool _cargando = false;
  bool get cargando => _cargando;

  String? _error;
  String? get error => _error;

  bool _destruido = false;

  Future<void> iniciarSesion(String email, String password) async {
    if (_cargando) return; // Evita doble toque en el botón.

    if (email.trim().isEmpty || password.isEmpty) {
      _error = 'Ingresa tu correo y tu contraseña.';
      notifyListeners();
      return;
    }

    _cargando = true;
    _error = null;
    notifyListeners();

    try {
      final nombre = await _auth.iniciarSesion(email, password);
      _sesion.sesionIniciada(nombre);
    } on ApiException catch (e) {
      _error = switch (e.codigoEstado) {
        401 => 'Correo o contraseña incorrectos.',
        429 => 'Demasiados intentos. Espera un minuto.',
        _ => e.mensaje,
      };
    } finally {
      _cargando = false;
      // Si el login funcionó, esta pantalla ya se destruyó: no notificamos a nadie.
      if (!_destruido) notifyListeners();
    }
  }

  @override
  void dispose() {
    _destruido = true;
    super.dispose();
  }
}
