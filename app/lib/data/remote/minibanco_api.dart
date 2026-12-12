import 'package:dio/dio.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../models/cuenta.dart';
import '../models/movimiento.dart';
import '../models/tokens.dart';
import '../models/transferencia.dart';

/// "Data source" remoto: traduce cada endpoint de la API a un método Dart tipado.
/// Es la única clase que conoce URLs y JSON. Los repositorios trabajan con modelos.
class MiniBancoApi {
  MiniBancoApi(this._cliente);

  final ApiClient _cliente;

  Future<Tokens> login(String email, String password) => _ejecutar(() async {
    final r = await _cliente.dioSinAuth.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'email': email, 'password': password},
    );
    return Tokens.fromApi(r.data!);
  });

  /// [fidDispositivo]: si se envía, este teléfono deja de recibir notificaciones push.
  Future<void> logout(String refreshToken, {String? fidDispositivo}) =>
      _ejecutar(() async {
        await _cliente.dioSinAuth.post<void>(
          '/api/auth/logout',
          data: {
            'refreshToken': refreshToken,
            'fidDispositivo': ?fidDispositivo,
          },
        );
      });

  Future<void> registrarDispositivo(String fid) => _ejecutar(() async {
    await _cliente.dio.put<void>('/api/dispositivos', data: {'fid': fid});
  });

  Future<List<Cuenta>> cuentas() => _ejecutar(() async {
    final r = await _cliente.dio.get<List<dynamic>>('/api/cuentas');
    return r.data!
        .map((j) => Cuenta.fromJson(j as Map<String, dynamic>))
        .toList();
  });

  Future<List<Movimiento>> movimientos(int cuentaId, {int tamano = 50}) =>
      _ejecutar(() async {
        final r = await _cliente.dio.get<List<dynamic>>(
          '/api/cuentas/$cuentaId/movimientos',
          queryParameters: {'pagina': 1, 'tamano': tamano},
        );
        return r.data!
            .map(
              (j) => Movimiento.fromJson(
                j as Map<String, dynamic>,
                cuentaId: cuentaId,
              ),
            )
            .toList();
      });

  Future<ResultadoTransferencia> transferir(
    SolicitudTransferencia solicitud,
    String claveIdempotencia,
  ) => _ejecutar(() async {
    final r = await _cliente.dio.post<Map<String, dynamic>>(
      '/api/transferencias',
      data: solicitud.toJson(),
      options: Options(headers: {'Idempotency-Key': claveIdempotencia}),
    );
    return ResultadoTransferencia.fromJson(r.data!);
  });

  /// Convierte DioException en ApiException para que nadie fuera de aquí dependa de Dio.
  Future<T> _ejecutar<T>(Future<T> Function() accion) async {
    try {
      return await accion();
    } on DioException catch (e) {
      throw ApiException.desde(e);
    }
  }
}
