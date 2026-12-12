import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/core/api/api_exception.dart';
import 'package:minibanco/ui/login/login_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../mocks.dart';

void main() {
  late MockAuthRepository auth;
  late MockSesionViewModel sesion;
  late LoginViewModel vm;

  setUp(() {
    auth = MockAuthRepository();
    sesion = MockSesionViewModel();
    vm = LoginViewModel(auth: auth, sesion: sesion);
  });

  test(
    'con credenciales correctas inicia la sesión con el nombre del usuario',
    () async {
      when(() => auth.iniciarSesion('ana@minibanco.test', 'clave'))
          .thenAnswer((_) async => 'Ana Pérez');

      await vm.iniciarSesion('ana@minibanco.test', 'clave');

      verify(() => sesion.sesionIniciada('Ana Pérez')).called(1);
      expect(vm.error, isNull);
      expect(vm.cargando, isFalse);
    },
  );

  test('con campos vacíos muestra un error y no llama a la API', () async {
    await vm.iniciarSesion('  ', '');

    expect(vm.error, 'Ingresa tu correo y tu contraseña.');
    verifyNever(() => auth.iniciarSesion(any(), any()));
  });

  test('un 401 se traduce a un mensaje claro y no inicia sesión', () async {
    when(() => auth.iniciarSesion(any(), any())).thenThrow(
      const ApiException('Credenciales inválidas.', codigoEstado: 401),
    );

    await vm.iniciarSesion('ana@minibanco.test', 'mala');

    expect(vm.error, 'Correo o contraseña incorrectos.');
    verifyNever(() => sesion.sesionIniciada(any()));
  });

  test('sin conexión muestra el mensaje de red', () async {
    when(() => auth.iniciarSesion(any(), any())).thenThrow(
      const ApiException('Sin conexión con el servidor.', sinConexion: true),
    );

    await vm.iniciarSesion('ana@minibanco.test', 'clave');

    expect(vm.error, 'Sin conexión con el servidor.');
  });

  test(
    'mientras espera la respuesta está cargando e ignora toques repetidos',
    () async {
      final respuesta = Completer<String>();
      when(() => auth.iniciarSesion(any(), any()))
          .thenAnswer((_) => respuesta.future);

      final primera = vm.iniciarSesion('ana@minibanco.test', 'clave');
      expect(vm.cargando, isTrue);
      await vm.iniciarSesion('ana@minibanco.test', 'clave'); // segundo toque

      respuesta.complete('Ana Pérez');
      await primera;

      verify(() => auth.iniciarSesion(any(), any())).called(1);
      expect(vm.cargando, isFalse);
    },
  );
}
