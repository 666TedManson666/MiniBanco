import 'package:intl/intl.dart';

/// Dart no tiene un tipo `decimal` como C#: `double` no representa bien 0.10.
/// Por eso en la app el dinero SIEMPRE se maneja como entero de centavos.

/// Convierte el número que llega en el JSON (p. ej. 1250.5) a centavos (125050).
/// `round()` corrige errores binarios como 0.29 * 100 = 28.999999999999996.
int aCentavos(num valor) => (valor * 100).round();

/// Para enviar a la API: 2550 -> 25.5 (el servidor lo lee como decimal exacto).
num aDecimal(int centavos) => centavos / 100;

final _formatos = <String, NumberFormat>{};

/// 125050, 'USD' -> "$1,250.50"
String formatearMonto(int centavos, String moneda) {
  final formato = _formatos.putIfAbsent(
    moneda,
    () => NumberFormat.currency(
      locale: 'en_US',
      name: moneda,
      symbol: moneda == 'USD' ? r'$' : '$moneda ',
      decimalDigits: 2,
    ),
  );
  return formato.format(centavos / 100);
}

final _patronMonto = RegExp(r'^\d{1,7}([.,]\d{1,2})?$');

/// Lee lo que escribió el usuario ("25", "25.5", "25,50") SIN pasar por double.
/// Devuelve null si el formato no es válido.
int? parsearMonto(String texto) {
  final limpio = texto.trim();
  if (!_patronMonto.hasMatch(limpio)) return null;

  final partes = limpio.replaceAll(',', '.').split('.');
  final enteros = int.parse(partes[0]);
  final decimales = partes.length == 2 ? partes[1].padRight(2, '0') : '00';
  return enteros * 100 + int.parse(decimales);
}

/// "0401000003" -> "****0003"
String enmascararCuenta(String numero) =>
    numero.length <= 4 ? numero : '****${numero.substring(numero.length - 4)}';
