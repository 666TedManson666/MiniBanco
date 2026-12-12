import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/core/dinero.dart';

void main() {
  group('aCentavos', () {
    test('corrige el error binario de double', () {
      expect(0.29 * 100, isNot(29)); // 28.999999999999996
      expect(aCentavos(0.29), 29);
      expect(aCentavos(1250.5), 125050);
    });
  });

  group('parsearMonto', () {
    test('acepta punto o coma y hasta 2 decimales', () {
      expect(parsearMonto('25'), 2500);
      expect(parsearMonto('25.5'), 2550);
      expect(parsearMonto('25,05'), 2505);
      expect(parsearMonto(' 0.01 '), 1);
    });

    test('rechaza formatos inválidos', () {
      for (final texto in ['', 'abc', '1.234', '-5', '1,000.00', '12.']) {
        expect(parsearMonto(texto), isNull, reason: texto);
      }
    });
  });

  test('formatearMonto usa separadores de miles y 2 decimales', () {
    expect(formatearMonto(125050, 'USD'), r'$1,250.50');
  });

  test('enmascararCuenta deja visibles los últimos 4 dígitos', () {
    expect(enmascararCuenta('0401000003'), '****0003');
  });
}
