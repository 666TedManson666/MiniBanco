import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/api/api_exception.dart';
import '../../core/dinero.dart';
import '../../data/models/cuenta.dart';
import '../../data/models/transferencia.dart';
import '../../data/repositories/transferencias_repository.dart';

class TransferenciaViewModel extends ChangeNotifier {
  TransferenciaViewModel({
    required this._repositorio,
    required this.cuentas,
    String Function()? generarClave,
  }) : _generarClave = generarClave ?? const Uuid().v4,
       _cuentaOrigen = cuentas.isEmpty ? null : cuentas.first;

  /// Mismo tope que la API (TransferenciaService.MontoMaximo).
  static const montoMaximoCentavos = 1000000;

  final TransferenciasRepository _repositorio;
  final String Function() _generarClave;
  final List<Cuenta> cuentas;

  Cuenta? _cuentaOrigen;
  Cuenta? get cuentaOrigen => _cuentaOrigen;

  SolicitudTransferencia? _pendiente;
  SolicitudTransferencia? get pendiente => _pendiente;

  String? _claveIdempotencia;
  String? get claveIdempotencia => _claveIdempotencia;

  bool _enviando = false;
  bool get enviando => _enviando;

  String? _error;
  String? get error => _error;

  bool _destruido = false;

  void seleccionarOrigen(Cuenta? cuenta) {
    _cuentaOrigen = cuenta;
    _notificar();
  }

  // ---------- Validaciones del formulario (la API vuelve a validar todo) ----------

  String? validarDestino(String? valor) {
    final numero = valor?.trim() ?? '';
    if (!RegExp(r'^\d{10}$').hasMatch(numero)) {
      return 'El número de cuenta tiene 10 dígitos.';
    }
    if (numero == _cuentaOrigen?.numero) {
      return 'Elige una cuenta distinta a la de origen.';
    }
    return null;
  }

  String? validarMonto(String? valor) {
    final centavos = parsearMonto(valor ?? '');
    if (centavos == null) return 'Monto inválido (ejemplo: 25.50).';
    if (centavos <= 0) return 'El monto debe ser mayor que 0.';
    if (centavos > montoMaximoCentavos) {
      return 'El máximo por transferencia es ${formatearMonto(montoMaximoCentavos, 'USD')}.';
    }
    final origen = _cuentaOrigen;
    if (origen != null && centavos > origen.saldoCentavos) {
      return 'Saldo insuficiente (${origen.saldoFormateado}).';
    }
    return null;
  }

  // ---------- Flujo: preparar -> confirmar ----------

  /// Arma la solicitud que se mostrará en el diálogo de confirmación.
  ///
  /// La clave de idempotencia identifica la INTENCIÓN de transferir: si el usuario
  /// reintenta exactamente la misma transferencia tras un fallo de red, reutilizamos
  /// la clave (la API no cobra dos veces). Si cambia algún dato, es otra intención: clave nueva.
  SolicitudTransferencia prepararConfirmacion({
    required String numeroDestino,
    required String montoTexto,
    String? descripcion,
  }) {
    final texto = descripcion?.trim();
    final solicitud = SolicitudTransferencia(
      cuentaOrigenId: _cuentaOrigen!.id,
      numeroCuentaDestino: numeroDestino.trim(),
      montoCentavos: parsearMonto(montoTexto)!,
      descripcion: (texto == null || texto.isEmpty) ? null : texto,
    );
    if (solicitud != _pendiente || _claveIdempotencia == null) {
      _claveIdempotencia = _generarClave();
    }
    _pendiente = solicitud;
    _error = null;
    return solicitud;
  }

  Future<ResultadoTransferencia?> confirmar() async {
    final solicitud = _pendiente;
    final clave = _claveIdempotencia;
    if (_enviando || solicitud == null || clave == null) return null;

    _enviando = true;
    _error = null;
    _notificar();
    try {
      final resultado = await _repositorio.transferir(solicitud, clave);
      // Éxito: esta intención ya se cumplió. Una transferencia igual después es OTRA transferencia.
      _pendiente = null;
      _claveIdempotencia = null;
      return resultado;
    } on ApiException catch (e) {
      _error = e.sinConexion
          ? 'No se pudo confirmar por falta de conexión. Puedes reintentar: no se cobrará dos veces.'
          : e.mensaje;
      return null;
    } finally {
      _enviando = false;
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
