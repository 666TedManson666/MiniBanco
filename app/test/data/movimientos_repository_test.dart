import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/core/api/api_exception.dart';
import 'package:minibanco/data/models/movimiento.dart';
import 'package:minibanco/data/repositories/movimientos_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../mocks.dart';

void main() {
  late MockMiniBancoApi api;
  late MockMovimientosLocalDataSource local;
  late MovimientosRepository repositorio;
  final ahora = DateTime.utc(2026, 12, 11, 15);
  final ayer = ahora.subtract(const Duration(days: 1));

  final remotos = [
    Movimiento(
      id: 2,
      cuentaId: 1,
      fechaUtc: ahora,
      esCredito: false,
      montoCentavos: 2550,
      saldoPosteriorCentavos: 122450,
      descripcion: 'Transferencia a ****0003',
    ),
  ];
  final enCache = [
    Movimiento(
      id: 1,
      cuentaId: 1,
      fechaUtc: ayer,
      esCredito: true,
      montoCentavos: 125000,
      saldoPosteriorCentavos: 125000,
      descripcion: 'Depósito inicial',
    ),
  ];

  setUpAll(() => registerFallbackValue(DateTime(2000)));

  setUp(() {
    api = MockMiniBancoApi();
    local = MockMovimientosLocalDataSource();
    repositorio = MovimientosRepository(
      api: api,
      local: local,
      reloj: () => ahora,
    );
    when(() => local.reemplazar(any(), any(), any())).thenAnswer((_) async {});
  });

  test(
    'con conexión devuelve datos frescos y los guarda en la caché',
    () async {
      when(() => api.movimientos(1)).thenAnswer((_) async => remotos);

      final r = await repositorio.obtener(1);

      expect(r.desdeCache, isFalse);
      expect(r.movimientos, same(remotos));
      expect(r.actualizadoEn, ahora);
      verify(() => local.reemplazar(1, remotos, ahora)).called(1);
      verifyNever(() => local.leer(any()));
    },
  );

  test('sin conexión devuelve la caché marcada como desdeCache', () async {
    when(() => api.movimientos(1)).thenThrow(
      const ApiException('Sin conexión con el servidor.', sinConexion: true),
    );
    when(() => local.leer(1))
        .thenAnswer((_) async => (movimientos: enCache, actualizadoUtc: ayer));

    final r = await repositorio.obtener(1);

    expect(r.desdeCache, isTrue);
    expect(r.movimientos, same(enCache));
    expect(r.actualizadoEn, ayer);
  });

  test(
    'sin conexión y sin caché propaga el error para que la UI lo muestre',
    () async {
      when(() => api.movimientos(1)).thenThrow(
        const ApiException('Sin conexión con el servidor.', sinConexion: true),
      );
      when(() => local.leer(1)).thenAnswer((_) async => null);

      expect(
        () => repositorio.obtener(1),
        throwsA(
          isA<ApiException>().having(
            (e) => e.sinConexion,
            'sinConexion',
            isTrue,
          ),
        ),
      );
    },
  );

  test('un error del servidor NO se disfraza con datos de la caché', () async {
    when(
      () => api.movimientos(1),
    ).thenThrow(const ApiException('Error del servidor.', codigoEstado: 500));

    await expectLater(repositorio.obtener(1), throwsA(isA<ApiException>()));
    verifyNever(() => local.leer(any()));
  });

  test(
    'si falla la escritura en caché igual muestra los datos frescos',
    () async {
      when(() => api.movimientos(1)).thenAnswer((_) async => remotos);
      when(() => local.reemplazar(any(), any(), any()))
          .thenThrow(Exception('disco lleno'));

      final r = await repositorio.obtener(1);

      expect(r.movimientos, same(remotos));
      expect(r.desdeCache, isFalse);
    },
  );

  test('borrarCache borra todo el almacenamiento local', () async {
    when(() => local.borrarTodo()).thenAnswer((_) async {});

    await repositorio.borrarCache();

    verify(() => local.borrarTodo()).called(1);
  });
}
