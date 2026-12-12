import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/core/api/api_exception.dart';
import 'package:minibanco/ui/cuentas/cuentas_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks.dart';

void main() {
  late MockCuentasRepository repositorio;
  late CuentasViewModel vm;

  setUp(() {
    repositorio = MockCuentasRepository();
    vm = CuentasViewModel(repositorio: repositorio);
  });

  test('carga las cuentas y notifica a la vista', () async {
    when(() => repositorio.obtenerCuentas())
        .thenAnswer((_) async => const [cuentaAhorro, cuentaCorriente]);
    var notificaciones = 0;
    vm.addListener(() => notificaciones++);

    await vm.cargar();

    expect(vm.cuentas, hasLength(2));
    expect(vm.cargando, isFalse);
    expect(notificaciones, 2); // "cargando" y "listo"
  });

  test('si falla conserva el mensaje de error', () async {
    when(() => repositorio.obtenerCuentas()).thenThrow(
      const ApiException('Sin conexión con el servidor.', sinConexion: true),
    );

    await vm.cargar();

    expect(vm.error, 'Sin conexión con el servidor.');
    expect(vm.cuentas, isEmpty);
  });
}
