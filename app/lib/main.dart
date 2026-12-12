import 'package:flutter/material.dart';

import 'app/dependencias.dart';
import 'app/minibanco_app.dart';
import 'config/app_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.validar(); // Falla rápido si la configuración de compilación es insegura.

  final dependencias = Dependencias.crear();
  runApp(MiniBancoApp(dependencias: dependencias));
  dependencias.sesion.iniciar();
}
