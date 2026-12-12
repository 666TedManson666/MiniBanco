import '../../core/dinero.dart';

class Cuenta {
  const Cuenta({
    required this.id,
    required this.numero,
    required this.tipo,
    required this.moneda,
    required this.saldoCentavos,
  });

  final int id;
  final String numero;
  final String tipo;
  final String moneda;
  final int saldoCentavos;

  factory Cuenta.fromJson(Map<String, dynamic> json) => Cuenta(
    id: json['id'] as int,
    numero: json['numero'] as String,
    tipo: json['tipo'] as String,
    moneda: json['moneda'] as String,
    saldoCentavos: aCentavos(json['saldo'] as num),
  );

  String get saldoFormateado => formatearMonto(saldoCentavos, moneda);
  String get numeroEnmascarado => enmascararCuenta(numero);
  String get descripcion => '$tipo $numeroEnmascarado';
}
