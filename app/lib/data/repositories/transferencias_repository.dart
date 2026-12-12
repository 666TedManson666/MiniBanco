import '../models/transferencia.dart';
import '../remote/minibanco_api.dart';

class TransferenciasRepository {
  TransferenciasRepository({required this._api});

  final MiniBancoApi _api;

  /// [claveIdempotencia] la genera el ViewModel UNA vez por intención de transferir:
  /// si la red falla y el usuario reintenta, se reenvía la MISMA clave y la API no cobra dos veces.
  Future<ResultadoTransferencia> transferir(
    SolicitudTransferencia solicitud,
    String claveIdempotencia,
  ) => _api.transferir(solicitud, claveIdempotencia);
}
