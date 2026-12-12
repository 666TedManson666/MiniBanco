import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/ui/sesion/sesion_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks.dart';

/// fake_async controla el tiempo: `async.elapse(5 min)` ejecuta al instante los Timer
/// que vencerían en esos 5 minutos. Así probamos la inactividad sin esperar de verdad.
void main() {
  const limite = Duration(minutes: 5);
  final inicio = DateTime(2026, 12, 11, 10);
  late MockAuthRepository auth;

  setUp(() {
    auth = MockAuthRepository();
    when(() => auth.cerrarSesion()).thenAnswer((_) async {});
    when(() => auth.guardarUltimaActividad(any())).thenAnswer((_) async {});
  });

  setUpAll(() => registerFallbackValue(DateTime(2000)));

  /// Crea el ViewModel dentro de la "zona" de fake_async. [saltoFueraDeLaApp] simula
  /// tiempo que pasa con la app en segundo plano (cuando Android pausa los Timer).
  ({SesionViewModel vm, void Function(Duration) saltar}) crear(
    FakeAsync async,
  ) {
    var salto = Duration.zero;
    final vm = SesionViewModel(
      auth: auth,
      tiempoInactividad: limite,
      reloj: () => inicio.add(async.elapsed + salto),
    );
    return (vm: vm, saltar: (d) => salto += d);
  }

  test('cierra la sesión al cumplirse el tiempo sin actividad', () {
    fakeAsync((async) {
      final (:vm, saltar: _) = crear(async);
      vm.sesionIniciada('Ana Pérez');

      async.elapse(const Duration(minutes: 4, seconds: 59));
      expect(vm.estado, EstadoSesion.autenticado);

      async.elapse(const Duration(seconds: 2));
      async.flushMicrotasks();
      expect(vm.estado, EstadoSesion.noAutenticado);
      expect(vm.aviso, SesionViewModel.avisoInactividad);
      verify(() => auth.cerrarSesion()).called(1);
    });
  });

  test('cada toque reinicia el contador', () {
    fakeAsync((async) {
      final (:vm, saltar: _) = crear(async);
      vm.sesionIniciada('Ana Pérez');

      async.elapse(const Duration(minutes: 4));
      vm.registrarActividad();
      async.elapse(const Duration(minutes: 4));
      expect(vm.estado, EstadoSesion.autenticado);

      async.elapse(const Duration(minutes: 1, seconds: 1));
      async.flushMicrotasks();
      expect(vm.estado, EstadoSesion.noAutenticado);
    });
  });

  test('al volver de segundo plano tras demasiado tiempo cierra la sesión', () {
    fakeAsync((async) {
      final (:vm, :saltar) = crear(async);
      vm.sesionIniciada('Ana Pérez');

      saltar(
        const Duration(minutes: 10),
      ); // tiempo con la app oculta (Timer pausado)
      vm.alMostrarApp();
      async.flushMicrotasks();

      expect(vm.estado, EstadoSesion.noAutenticado);
    });
  });

  test('al volver de segundo plano a tiempo la sesión sigue', () {
    fakeAsync((async) {
      final (:vm, :saltar) = crear(async);
      vm.sesionIniciada('Ana Pérez');

      saltar(const Duration(minutes: 2));
      vm.alMostrarApp();

      expect(vm.estado, EstadoSesion.autenticado);
    });
  });

  test('al ocultar la app guarda la hora de la última actividad', () {
    fakeAsync((async) {
      final (:vm, saltar: _) = crear(async);
      vm.sesionIniciada('Ana Pérez');

      vm.alOcultarApp();
      async.flushMicrotasks();

      verify(() => auth.guardarUltimaActividad(inicio)).called(1);
    });
  });

  group('al abrir la app', () {
    test('con actividad reciente restaura la sesión', () {
      fakeAsync((async) {
        final (:vm, saltar: _) = crear(async);
        when(() => auth.restaurarSesion()).thenAnswer((_) async => 'Ana Pérez');
        when(
          () => auth.leerUltimaActividad(),
        ).thenAnswer((_) async => inicio.subtract(const Duration(minutes: 1)));

        vm.iniciar();
        async.flushMicrotasks();

        expect(vm.estado, EstadoSesion.autenticado);
        expect(vm.nombreUsuario, 'Ana Pérez');
      });
    });

    test('si pasó demasiado tiempo cierra la sesión y revoca los tokens', () {
      fakeAsync((async) {
        final (:vm, saltar: _) = crear(async);
        when(() => auth.restaurarSesion()).thenAnswer((_) async => 'Ana Pérez');
        when(() => auth.leerUltimaActividad())
            .thenAnswer((_) async => inicio.subtract(const Duration(hours: 2)));

        vm.iniciar();
        async.flushMicrotasks();

        expect(vm.estado, EstadoSesion.noAutenticado);
        expect(vm.aviso, SesionViewModel.avisoInactividad);
        verify(() => auth.cerrarSesion()).called(1);
      });
    });

    test('sin tokens guardados muestra el login', () {
      fakeAsync((async) {
        final (:vm, saltar: _) = crear(async);
        when(() => auth.restaurarSesion()).thenAnswer((_) async => null);

        vm.iniciar();
        async.flushMicrotasks();

        expect(vm.estado, EstadoSesion.noAutenticado);
        expect(vm.aviso, isNull);
      });
    });
  });

  test(
    'al cerrar sesión ejecuta las limpiezas registradas aunque una falle',
    () async {
      final vm = SesionViewModel(auth: auth, tiempoInactividad: limite);
      final ejecutadas = <String>[];
      vm.alCerrarSesion(() async => throw Exception('falla'));
      vm.alCerrarSesion(() async => ejecutadas.add('cache'));
      vm.sesionIniciada('Ana Pérez');

      await vm.cerrarSesion();

      expect(ejecutadas, ['cache']);
      vm.dispose();
    },
  );
}
