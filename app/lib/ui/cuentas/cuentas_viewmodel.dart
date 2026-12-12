import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../../data/models/cuenta.dart';
import '../../data/repositories/cuentas_repository.dart';

class CuentasViewModel extends ChangeNotifier {
  CuentasViewModel({required this._repositorio});

  final CuentasRepository _repositorio;

  List<Cuenta> _cuentas = const [];
  List<Cuenta> get cuentas => _cuentas;

  bool _cargando = false;
  bool get cargando => _cargando;

  String? _error;
  String? get error => _error;

  bool _destruido = false;

  Future<void> cargar() async {
    _cargando = true;
    _error = null;
    _notificar();
    try {
      _cuentas = await _repositorio.obtenerCuentas();
    } on ApiException catch (e) {
      _error = e.mensaje;
    } finally {
      _cargando = false;
      _notificar();
    }
  }

  void _notificar() {
    if (!_destruido) notifyListeners();
  }

  @override
  void dispose() {
    _destruido = true;
    super.dispose();
  }
}
