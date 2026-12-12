import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/core/api/api_exception.dart';
import 'package:minibanco/data/models/transferencia.dart';
import 'package:minibanco/ui/transferencia/transferencia_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks.dart';

void main() {
  late MockTransferenciasRepository repositorio;
  late TransferenciaViewModel vm;
  var contadorClaves = 0;

  final resultado = ResultadoTransferencia(
    referencia: 'ref-1',
    numeroCuentaDestino: '0401000003',
    montoCentavos: 2550,
    saldoOrigenCentavos: 122450,
    fechaUtc: DateTime.utc(2026, 12, 11),
  );

  setUpAll(registrarValoresDeRelleno);

  setUp(() {
    repositorio = MockTransferenciasRepository();
    contadorClaves = 0;
    vm = TransferenciaViewModel(
      repositorio: repositorio,
      cuentas: const [cuentaAhorro, cuentaCorriente],
      generarClave: () =>
          'clave-${++contadorClaves}', // Determinista para poder comprobarla.
    );
  });

  void preparar({String monto = '25.50', String destino = '0401000003'}) =>
      vm.prepararConfirmacion(numeroDestino: destino, montoTexto: monto);

  group('validaciones', () {
    test(
      'rechaza cuentas destino que no tienen 10 dígitos o son la de origen',
      () {
        expect(vm.validarDestino('123'), isNotNull);
        expect(
          vm.validarDestino('0401000001'),
          'Elige una cuenta distinta a la de origen.',
        );
        expect(vm.validarDestino('0401000003'), isNull);
      },
    );

    test('rechaza montos inválidos, cero o mayores al saldo', () {
      expect(vm.validarMonto('abc'), isNotNull);
      expect(vm.validarMonto('0'), 'El monto debe ser mayor que 0.');
      expect(vm.validarMonto('1250.01'), startsWith('Saldo insuficiente'));
      expect(vm.validarMonto('1250'), isNull);
    });
  });

  group('clave de idempotencia', () {
    test('reintentar la MISMA transferencia tras un fallo de red reutiliza la clave', () async {
      when(() => repositorio.transferir(any(), any())).thenThrow(
        const ApiException('Sin conexión con el servidor.', sinConexion: true),
      );

      preparar();
      await vm.confirmar();
      preparar(); // el usuario vuelve a tocar "Continuar" con los mismos datos
      await vm.confirmar();

      verify(() => repositorio.transferir(any(), 'clave-1')).called(2);
      expect(vm.error, contains('no se cobrará dos veces'));
    });

    test(
      'si el usuario cambia el monto es otra transferencia: clave nueva',
      () {
        preparar(monto: '25.50');
        final primera = vm.claveIdempotencia;
        preparar(monto: '30');

        expect(vm.claveIdempotencia, isNot(primera));
      },
    );

    test(
      'tras un éxito, repetir la misma transferencia usa una clave nueva',
      () async {
        when(() => repositorio.transferir(any(), any()))
            .thenAnswer((_) async => resultado);

        preparar();
        await vm.confirmar();
        preparar();

        expect(vm.claveIdempotencia, 'clave-2');
      },
    );
  });

  test(
    'confirmar envía la solicitud en centavos y devuelve el resultado',
    () async {
      when(() => repositorio.transferir(any(), any()))
          .thenAnswer((_) async => resultado);

      preparar(monto: '25,5');
      final r = await vm.confirmar();

      final enviada =
          verify(() => repositorio.transferir(captureAny(), any()))
                  .captured
                  .single
              as SolicitudTransferencia;
      expect(enviada.montoCentavos, 2550);
      expect(enviada.cuentaOrigenId, cuentaAhorro.id);
      expect(enviada.toJson()['monto'], 25.5);
      expect(r, same(resultado));
      expect(vm.enviando, isFalse);
    },
  );

  test('un rechazo de negocio muestra el mensaje de la API', () async {
    when(
      () => repositorio.transferir(any(), any()),
    ).thenThrow(const ApiException('Fondos insuficientes.', codigoEstado: 422));

    preparar();
    final r = await vm.confirmar();

    expect(r, isNull);
    expect(vm.error, 'Fondos insuficientes.');
  });
}
