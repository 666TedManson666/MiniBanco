import '../../core/api/api_exception.dart';
import '../../core/storage/token_storage.dart';
import '../remote/minibanco_api.dart';

/// Repositorio de autenticación: decide DE DÓNDE salen los datos (API, almacenamiento seguro)
/// para que el ViewModel solo pida "inicia sesión" sin saber cómo se hace.
class AuthRepository {
  AuthRepository({
    required this._api,
    required this._tokens,
    String? Function()? fidDispositivo,
  }) : _fidDispositivo = fidDispositivo ?? _sinDispositivo;

  static String? _sinDispositivo() => null;

  final MiniBancoApi _api;
  final TokenStorage _tokens;

  /// FID de push de este teléfono (si hay): al cerrar sesión se da de baja en el servidor.
  final String? Function() _fidDispositivo;

  /// Devuelve el nombre del usuario. Lanza [ApiException] si falla.
  Future<String> iniciarSesion(String email, String password) async {
    final tokens = await _api.login(email.trim(), password);
    await _tokens.guardar(tokens);
    return tokens.nombreCompleto;
  }

  /// Al abrir la app: si hay tokens guardados, la sesión continúa.
  /// No llamamos a la API aquí: si el access token venció, el interceptor lo renovará
  /// en la primera petición (y así la app también abre sin conexión).
  Future<String?> restaurarSesion() async {
    final tokens = await _tokens.leer();
    return tokens?.nombreCompleto;
  }

  /// Momento de la última interacción, persistido (cifrado) para sobrevivir a cerrar la app.
  Future<DateTime?> leerUltimaActividad() => _tokens.leerUltimaActividad();

  Future<void> guardarUltimaActividad(DateTime momento) =>
      _tokens.guardarUltimaActividad(momento);

  Future<void> cerrarSesion() async {
    final tokens = await _tokens.leer();
    await _tokens.borrar(); // Primero lo local: aunque no haya red, la sesión queda cerrada aquí.
    if (tokens == null) return;
    try {
      // Luego revocamos en el servidor (y este teléfono deja de recibir avisos).
      await _api.logout(tokens.refreshToken, fidDispositivo: _fidDispositivo());
    } on ApiException {
      // Sin red: el refresh token caducará solo. No bloqueamos el cierre de sesión.
    }
  }
}
