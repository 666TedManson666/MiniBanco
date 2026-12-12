import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/app/tema.dart';
import 'package:minibanco/data/models/movimiento.dart';
import 'package:minibanco/data/repositories/cuentas_repository.dart';
import 'package:minibanco/data/repositories/movimientos_repository.dart';
import 'package:minibanco/data/repositories/transferencias_repository.dart';
import 'package:minibanco/ui/inicio/inicio_view.dart';
import 'package:minibanco/ui/sesion/sesion_viewmodel.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import '../../mocks.dart';

void main() {
  late MockCuentasRepository cuentas;
  late MockMovimientosRepository movimientos;
  late MockSesionViewModel sesion;

  setUp(() {
    cuentas = MockCuentasRepository();
    movimientos = MockMovimientosRepository();
    sesion = MockSesionViewModel();
    when(() => sesion.nombreUsuario).thenReturn('Ana Pérez');
    when(() => cuentas.obtenerCuentas())
        .thenAnswer((_) async => const [cuentaAhorro, cuentaCorriente]);
    when(() => movimientos.obtener(any())).thenAnswer(
      (invocacion) async => ResultadoMovimientos(
        movimientos: [
          Movimiento(
            id: 1,
            cuentaId: invocacion.positionalArguments.first as int,
            fechaUtc: DateTime.utc(2026, 12, 1),
            esCredito: true,
            montoCentavos: 5000,
            saldoPosteriorCentavos: 125000,
            descripcion:
                'Depósito de cuenta ${invocacion.positionalArguments.first}',
          ),
        ],
        desdeCache: false,
        actualizadoEn: DateTime.utc(2026, 12, 12),
      ),
    );
  });

  Future<void> mostrar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340); // teléfono vertical
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<CuentasRepository>.value(value: cuentas),
          Provider<MovimientosRepository>.value(value: movimientos),
          Provider<TransferenciasRepository>.value(
            value: MockTransferenciasRepository(),
          ),
          ChangeNotifierProvider<SesionViewModel>.value(value: sesion),
        ],
        child: MaterialApp(
          theme: TemaMiniBanco.oscuro,
          home: InicioView.conViewModel(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Inicio muestra el saldo total de todas las cuentas', (
    tester,
  ) async {
    await mostrar(tester);

    expect(find.text('Ana'), findsOneWidget); // primer nombre en el saludo
    // 1,250.00 + 300.50
    expect(
      tester.widget<Text>(find.byKey(const Key('saldo_total'))).data,
      r'$1,550.50',
    );
  });

  testWidgets('la barra de vidrio lleva a cada una de las 4 secciones', (
    tester,
  ) async {
    await mostrar(tester);

    await tester.tap(find.byKey(const Key('nav_3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('perfil_cerrar_sesion')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('transferencia_destino')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_1')));
    await tester.pumpAndSettle();
    expect(find.text('Depósito de cuenta 1'), findsOneWidget);
  });

  testWidgets('deslizar con el dedo cambia de sección', (tester) async {
    await mostrar(tester);

    // Menos que el ancho de la pantalla (360): un gesto = una sección.
    await tester.fling(find.byType(PageView), const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Depósito de cuenta 1'), findsOneWidget);
  });

  testWidgets('tocar una cuenta abre sus movimientos', (tester) async {
    await mostrar(tester);

    await tester.tap(find.text('Corriente'));
    await tester.pumpAndSettle();

    expect(find.text('Depósito de cuenta 2'), findsOneWidget);
    verify(() => movimientos.obtener(2)).called(1);
  });

  testWidgets('cerrar sesión desde Perfil', (tester) async {
    when(() => sesion.cerrarSesion()).thenAnswer((_) async {});
    await mostrar(tester);

    await tester.tap(find.byKey(const Key('nav_3')));
    await tester.pumpAndSettle();
    // El botón queda bajo la barra flotante: el usuario sube la lista para alcanzarlo.
    await tester.drag(find.text('Seguridad'), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('perfil_cerrar_sesion')));

    verify(() => sesion.cerrarSesion()).called(1);
  });
}
