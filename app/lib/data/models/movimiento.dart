import '../../core/dinero.dart';

class Movimiento {
  const Movimiento({
    required this.id,
    required this.cuentaId,
    required this.fechaUtc,
    required this.esCredito,
    required this.montoCentavos,
    required this.saldoPosteriorCentavos,
    required this.descripcion,
  });

  final int id;
  final int cuentaId;
  final DateTime fechaUtc;
  final bool esCredito;
  final int montoCentavos;
  final int saldoPosteriorCentavos;
  final String descripcion;

  /// Desde la API. La cuenta no viene en el JSON: la conoce quien pidió los movimientos.
  factory Movimiento.fromJson(
    Map<String, dynamic> json, {
    required int cuentaId,
  }) => Movimiento(
    id: json['id'] as int,
    cuentaId: cuentaId,
    fechaUtc: DateTime.parse(json['fechaUtc'] as String).toUtc(),
    esCredito: json['tipo'] == 'Credito',
    montoCentavos: aCentavos(json['monto'] as num),
    saldoPosteriorCentavos: aCentavos(json['saldoPosterior'] as num),
    descripcion: json['descripcion'] as String,
  );

  /// Desde/hacia una fila de SQLite. Dinero como INTEGER de centavos: SQLite no tiene decimal.
  factory Movimiento.fromFila(Map<String, Object?> fila) => Movimiento(
    id: fila['id']! as int,
    cuentaId: fila['cuenta_id']! as int,
    fechaUtc: DateTime.parse(fila['fecha_utc']! as String),
    esCredito: fila['es_credito'] == 1,
    montoCentavos: fila['monto_centavos']! as int,
    saldoPosteriorCentavos: fila['saldo_posterior_centavos']! as int,
    descripcion: fila['descripcion']! as String,
  );

  Map<String, Object?> aFila() => {
    'id': id,
    'cuenta_id': cuentaId,
    'fecha_utc': fechaUtc.toIso8601String(),
    'es_credito': esCredito ? 1 : 0,
    'monto_centavos': montoCentavos,
    'saldo_posterior_centavos': saldoPosteriorCentavos,
    'descripcion': descripcion,
  };

  /// Positivo si entra dinero, negativo si sale.
  int get montoConSigno => esCredito ? montoCentavos : -montoCentavos;
}
