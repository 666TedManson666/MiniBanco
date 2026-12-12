import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../local/movimientos_local_data_source.dart';
import '../models/movimiento.dart';
import '../remote/minibanco_api.dart';

/// Resultado con "metadatos": la UI necesita saber si los datos son frescos o vienen de la caché.
class ResultadoMovimientos {
  const ResultadoMovimientos({
    required this.movimientos,
    required this.desdeCache,
    required this.actualizadoEn,
  });

  final List<Movimiento> movimientos;
  final bool desdeCache;
  final DateTime actualizadoEn;
}

/// Aquí se ve para qué sirve el patrón Repository: el ViewModel pide "movimientos"
/// y este decide si vienen de la API o de SQLite. La pantalla no cambia nada.
///
/// Estrategia "red primero, caché como respaldo":
/// 1. Pide a la API; si responde, guarda en SQLite y devuelve datos frescos.
/// 2. Si NO hay conexión, devuelve lo guardado (marcado como `desdeCache`).
/// 3. Si la API respondió con un error (401, 404, 500...), NO usa la caché:
///    ocultar un error real del servidor con datos viejos sería engañoso.
class MovimientosRepository {
  MovimientosRepository({
    required this._api,
    required this._local,
    DateTime Function()? reloj,
  }) : _reloj = reloj ?? DateTime.now;

  final MiniBancoApi _api;
  final MovimientosLocalDataSource _local;
  final DateTime Function() _reloj;

  Future<ResultadoMovimientos> obtener(int cuentaId) async {
    try {
      final movimientos = await _api.movimientos(cuentaId);
      final ahora = _reloj().toUtc();
      await _guardarEnCache(cuentaId, movimientos, ahora);
      return ResultadoMovimientos(
        movimientos: movimientos,
        desdeCache: false,
        actualizadoEn: ahora,
      );
    } on ApiException catch (e) {
      if (!e.sinConexion) rethrow;
      final enCache = await _local.leer(cuentaId);
      // Sin red y sin nada guardado: no hay qué mostrar.
      if (enCache == null) rethrow;
      return ResultadoMovimientos(
        movimientos: enCache.movimientos,
        desdeCache: true,
        actualizadoEn: enCache.actualizadoUtc,
      );
    }
  }

  Future<void> borrarCache() => _local.borrarTodo();

  /// Un fallo al escribir la caché no debe impedir mostrar los datos frescos.
  Future<void> _guardarEnCache(
    int cuentaId,
    List<Movimiento> movimientos,
    DateTime ahora,
  ) async {
    try {
      await _local.reemplazar(cuentaId, movimientos, ahora);
    } catch (e) {
      debugPrint('No se pudo actualizar la caché de movimientos: $e');
    }
  }
}
