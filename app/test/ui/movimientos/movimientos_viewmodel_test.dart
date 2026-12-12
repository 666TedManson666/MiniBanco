import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/core/api/api_exception.dart';
import 'package:minibanco/data/models/movimiento.dart';
import 'package:minibanco/data/repositories/movimientos_repository.dart';
import 'package:minibanco/ui/movimientos/movimientos_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks.dart';

void main() {
  late MockMovimientosRepository repositorio;
  late MovimientosViewModel vm;
  final ayer = DateTime.utc(2026, 12, 10, 18);
  final movimiento = Movimiento(
    id: 1,
    cuentaId: 1,
    fechaUtc: ayer,
    esCredito: false,
    montoCentavos: 2550,
    saldoPosteriorCentavos: 122450,
    descripcion: 'Transferencia a ****0003',
  );

  setUp(() {
    repositorio = MockMovimientosRepository();
    vm = MovimientosViewModel(repositorio: repositorio, cuenta: cuentaAhorro);
  });

  test(
    'expone que los datos vienen de la caché para mostrar el aviso',
    () async {
      when(() => repositorio.obtener(1)).thenAnswer(
        (_) async => ResultadoMovimientos(
          movimientos: [movimiento],
          desdeCache: true,
          actualizadoEn: ayer,
        ),
      );

      await vm.cargar();

      expect(vm.movimientos, [movimiento]);
      expect(vm.desdeCache, isTrue);
      expect(vm.actualizadoEn, ayer);
      expect(vm.cargando, isFalse);
    },
  );

  test('si no hay datos ni caché muestra el error', () async {
    when(() => repositorio.obtener(1)).thenThrow(
      const ApiException('Sin conexión con el servidor.', sinConexion: true),
    );

    await vm.cargar();

    expect(vm.error, 'Sin conexión con el servidor.');
    expect(vm.movimientos, isEmpty);
  });

  test('no notifica si la pantalla se cerró durante la carga', () async {
    when(() => repositorio.obtener(1)).thenAnswer(
      (_) async => ResultadoMovimientos(
        movimientos: const [],
        desdeCache: false,
        actualizadoEn: ayer,
      ),
    );

    final carga = vm.cargar();
    vm.dispose(); // el usuario volvió atrás antes de que respondiera la API

    await expectLater(carga, completes); // sin "used after being disposed"
  });
}
