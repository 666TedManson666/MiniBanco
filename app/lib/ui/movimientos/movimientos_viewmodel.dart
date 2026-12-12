import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../../data/models/cuenta.dart';
import '../../data/models/movimiento.dart';
import '../../data/repositories/movimientos_repository.dart';

class MovimientosViewModel extends ChangeNotifier {
  MovimientosViewModel({required this._repositorio, required this.cuenta});

  final MovimientosRepository _repositorio;
  final Cuenta cuenta;

  List<Movimiento> _movimientos = const [];
  List<Movimiento> get movimientos => _movimientos;

  bool _desdeCache = false;
  bool get desdeCache => _desdeCache;

  DateTime? _actualizadoEn;
  DateTime? get actualizadoEn => _actualizadoEn;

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
      final resultado = await _repositorio.obtener(cuenta.id);
      _movimientos = resultado.movimientos;
      _desdeCache = resultado.desdeCache;
      _actualizadoEn = resultado.actualizadoEn;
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
