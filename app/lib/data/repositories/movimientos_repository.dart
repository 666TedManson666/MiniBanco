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

class MovimientosRepository {
  MovimientosRepository({required this._api, DateTime Function()? reloj})
    : _reloj = reloj ?? DateTime.now;

  final MiniBancoApi _api;
  final DateTime Function() _reloj;

  Future<ResultadoMovimientos> obtener(int cuentaId) async {
    final movimientos = await _api.movimientos(cuentaId);
    return ResultadoMovimientos(
      movimientos: movimientos,
      desdeCache: false,
      actualizadoEn: _reloj(),
    );
  }
}
