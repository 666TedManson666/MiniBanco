import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/core/api/api_exception.dart';
import 'package:minibanco/ui/login/login_view.dart';
import 'package:minibanco/ui/login/login_viewmodel.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import '../../mocks.dart';

/// Prueba de widget: dibuja la pantalla real en un entorno de prueba (sin emulador)
/// y la usa como lo haría una persona: escribir, tocar, leer lo que aparece.
void main() {
  late MockAuthRepository auth;
  late MockSesionViewModel sesion;

  setUp(() {
    auth = MockAuthRepository();
    sesion = MockSesionViewModel();
  });

  Future<void> mostrarLogin(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: ChangeNotifierProvider(
        create: (_) => LoginViewModel(auth: auth, sesion: sesion),
        child: const LoginView(),
      ),
    ),
  );

  final campoEmail = find.byKey(const Key('login_email'));
  final campoPassword = find.byKey(const Key('login_password'));
  final boton = find.byKey(const Key('login_boton'));

  testWidgets('envía el correo y la contraseña escritos al tocar Ingresar', (
    tester,
  ) async {
    when(() => auth.iniciarSesion(any(), any()))
        .thenAnswer((_) async => 'Ana Pérez');
    await mostrarLogin(tester);

    await tester.enterText(campoEmail, 'ana@minibanco.test');
    await tester.enterText(campoPassword, 'MiniBanco#2026');
    await tester.tap(boton);
    await tester.pump();

    verify(() => auth.iniciarSesion('ana@minibanco.test', 'MiniBanco#2026'))
        .called(1);
    verify(() => sesion.sesionIniciada('Ana Pérez')).called(1);
  });

  testWidgets('la contraseña se muestra oculta', (tester) async {
    await mostrarLogin(tester);

    final campo = tester.widget<TextField>(campoPassword);

    expect(campo.obscureText, isTrue);
  });

  testWidgets('muestra el error cuando las credenciales son incorrectas', (
    tester,
  ) async {
    when(() => auth.iniciarSesion(any(), any())).thenThrow(
      const ApiException('Credenciales inválidas.', codigoEstado: 401),
    );
    await mostrarLogin(tester);

    await tester.enterText(campoEmail, 'ana@minibanco.test');
    await tester.enterText(campoPassword, 'mala');
    await tester.tap(boton);
    await tester.pump();

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets('con campos vacíos avisa sin llamar al repositorio', (
    tester,
  ) async {
    await mostrarLogin(tester);

    await tester.tap(boton);
    await tester.pump();

    expect(find.text('Ingresa tu correo y tu contraseña.'), findsOneWidget);
    verifyNever(() => auth.iniciarSesion(any(), any()));
  });

  testWidgets('deshabilita el botón y muestra progreso mientras espera', (
    tester,
  ) async {
    final respuesta = Completer<String>();
    when(() => auth.iniciarSesion(any(), any()))
        .thenAnswer((_) => respuesta.future);
    await mostrarLogin(tester);

    await tester.enterText(campoEmail, 'ana@minibanco.test');
    await tester.enterText(campoPassword, 'clave');
    await tester.tap(boton);
    await tester.pump();

    expect(tester.widget<FilledButton>(boton).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    respuesta.complete('Ana Pérez');
    await tester.pumpAndSettle();
  });
}
