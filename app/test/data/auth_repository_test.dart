import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/core/api/api_exception.dart';
import 'package:minibanco/data/models/tokens.dart';
import 'package:minibanco/data/repositories/auth_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../mocks.dart';

void main() {
  late MockMiniBancoApi api;
  late MockTokenStorage almacen;
  String? fid;
  late AuthRepository repositorio;

  final tokens = Tokens(
    accessToken: 'access',
    refreshToken: 'refresh',
    accessTokenExpira: DateTime.utc(2026, 12, 11, 15, 15),
    nombreCompleto: 'Ana Pérez',
  );

  setUpAll(() => registerFallbackValue(tokens));

  setUp(() {
    api = MockMiniBancoApi();
    almacen = MockTokenStorage();
    fid = null;
    repositorio = AuthRepository(
      api: api,
      tokens: almacen,
      fidDispositivo: () => fid,
    );
    when(() => almacen.guardar(any())).thenAnswer((_) async {});
    when(() => almacen.borrar()).thenAnswer((_) async {});
  });

  test(
    'iniciar sesión guarda los tokens en el almacenamiento seguro',
    () async {
      when(() => api.login('ana@minibanco.test', 'clave'))
          .thenAnswer((_) async => tokens);

      final nombre = await repositorio.iniciarSesion(
        '  ana@minibanco.test ',
        'clave',
      );

      expect(nombre, 'Ana Pérez');
      verify(() => almacen.guardar(tokens)).called(1);
    },
  );

  test('si el login falla no guarda nada', () async {
    when(() => api.login(any(), any())).thenThrow(
      const ApiException('Credenciales inválidas.', codigoEstado: 401),
    );

    await expectLater(
      repositorio.iniciarSesion('ana@minibanco.test', 'mala'),
      throwsA(isA<ApiException>()),
    );
    verifyNever(() => almacen.guardar(any()));
  });

  test('cerrar sesión borra lo local y revoca en el servidor con el FID del teléfono', () async {
    fid = 'fid-123';
    when(() => almacen.leer()).thenAnswer((_) async => tokens);
    when(() => api.logout(any(), fidDispositivo: any(named: 'fidDispositivo')))
        .thenAnswer((_) async {});

    await repositorio.cerrarSesion();

    verifyInOrder([
      () => almacen.borrar(),
      () => api.logout('refresh', fidDispositivo: 'fid-123'),
    ]);
  });

  test('sin conexión la sesión se cierra igual en el teléfono', () async {
    when(() => almacen.leer()).thenAnswer((_) async => tokens);
    when(() => api.logout(any(), fidDispositivo: any(named: 'fidDispositivo')))
        .thenThrow(const ApiException('Sin conexión.', sinConexion: true));

    await repositorio.cerrarSesion(); // no lanza

    verify(() => almacen.borrar()).called(1);
  });
}
