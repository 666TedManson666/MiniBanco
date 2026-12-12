import '../models/cuenta.dart';
import '../remote/minibanco_api.dart';

class CuentasRepository {
  CuentasRepository({required this._api});

  final MiniBancoApi _api;

  Future<List<Cuenta>> obtenerCuentas() => _api.cuentas();
}
