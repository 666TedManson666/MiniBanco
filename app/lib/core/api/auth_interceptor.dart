import 'package:dio/dio.dart';

import '../../data/models/tokens.dart';
import '../storage/token_storage.dart';

/// Equivale a un DelegatingHandler de HttpClient en .NET:
/// 1. Añade `Authorization: Bearer <access token>` a cada petición.
/// 2. Si la API responde 401 (token vencido), renueva con el refresh token y reintenta UNA vez.
///
/// Es un [QueuedInterceptor]: los errores se procesan de uno en uno. Si 3 peticiones
/// reciben 401 a la vez, solo la primera renueva; las otras ven que el token ya cambió
/// y reintentan con el nuevo. Esto importa porque la API revoca la sesión entera si
/// alguien reutiliza un refresh token ya rotado.
class AuthInterceptor extends QueuedInterceptor {
  // `this._tokens` en un parámetro con nombre: quien llama escribe `tokens:` y
  // el valor va directo al campo privado (parámetros con nombre privados, Dart 3.10+).
  AuthInterceptor({
    required this._tokens,
    required this._dioReintento,
    required this._alExpirarSesion,
  });

  final TokenStorage _tokens;
  final Dio _dioReintento;
  final void Function() _alExpirarSesion;

  static const _reintentada = 'reintentada';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final tokens = await _tokens.leer();
    if (tokens != null) {
      options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final peticion = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        peticion.extra[_reintentada] == true) {
      return handler.next(err);
    }

    final actuales = await _tokens.leer();
    if (actuales == null) {
      _alExpirarSesion();
      return handler.next(err);
    }

    try {
      var vigentes = actuales;
      // ¿Otra petición ya renovó mientras esta esperaba en la cola? Entonces no renovamos otra vez.
      if (peticion.headers['Authorization'] ==
          'Bearer ${actuales.accessToken}') {
        vigentes = await _renovar(actuales.refreshToken);
        await _tokens.guardar(vigentes);
      }

      // Reintento con el cliente SIN interceptor para no entrar en un bucle de 401.
      peticion.headers['Authorization'] = 'Bearer ${vigentes.accessToken}';
      peticion.extra[_reintentada] = true;
      handler.resolve(await _dioReintento.fetch(peticion));
    } on DioException catch (e) {
      if (e.requestOptions.path.endsWith('/api/auth/refresh') &&
          e.response?.statusCode == 401) {
        // El refresh token caducó o fue revocado: la sesión terminó de verdad.
        await _tokens.borrar();
        _alExpirarSesion();
      }
      handler.next(e);
    }
  }

  Future<Tokens> _renovar(String refreshToken) async {
    final respuesta = await _dioReintento.post<Map<String, dynamic>>(
      '/api/auth/refresh',
      data: {'refreshToken': refreshToken},
    );
    return Tokens.fromApi(respuesta.data!);
  }
}
