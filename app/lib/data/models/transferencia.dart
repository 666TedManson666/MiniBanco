import '../../core/dinero.dart';

class SolicitudTransferencia {
  const SolicitudTransferencia({
    required this.cuentaOrigenId,
    required this.numeroCuentaDestino,
    required this.montoCentavos,
    this.descripcion,
  });

  final int cuentaOrigenId;
  final String numeroCuentaDestino;
  final int montoCentavos;
  final String? descripcion;

  Map<String, dynamic> toJson() => {
    'cuentaOrigenId': cuentaOrigenId,
    'numeroCuentaDestino': numeroCuentaDestino,
    'monto': aDecimal(montoCentavos),
    'descripcion': descripcion,
  };

  @override
  bool operator ==(Object other) =>
      other is SolicitudTransferencia &&
      other.cuentaOrigenId == cuentaOrigenId &&
      other.numeroCuentaDestino == numeroCuentaDestino &&
      other.montoCentavos == montoCentavos &&
      other.descripcion == descripcion;

  @override
  int get hashCode => Object.hash(
    cuentaOrigenId,
    numeroCuentaDestino,
    montoCentavos,
    descripcion,
  );
}

class ResultadoTransferencia {
  const ResultadoTransferencia({
    required this.referencia,
    required this.numeroCuentaDestino,
    required this.montoCentavos,
    required this.saldoOrigenCentavos,
    required this.fechaUtc,
  });

  final String referencia;
  final String numeroCuentaDestino;
  final int montoCentavos;
  final int saldoOrigenCentavos;
  final DateTime fechaUtc;

  factory ResultadoTransferencia.fromJson(Map<String, dynamic> json) =>
      ResultadoTransferencia(
        referencia: json['referencia'] as String,
        numeroCuentaDestino: json['numeroCuentaDestino'] as String,
        montoCentavos: aCentavos(json['monto'] as num),
        saldoOrigenCentavos: aCentavos(json['saldoOrigen'] as num),
        fechaUtc: DateTime.parse(json['fechaUtc'] as String).toUtc(),
      );
}
