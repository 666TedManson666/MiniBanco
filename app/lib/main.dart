import 'package:flutter/material.dart';

import 'app/dependencias.dart';
import 'app/minibanco_app.dart';
import 'config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.validar(); // Falla rápido si la configuración de compilación es insegura.

  final dependencias = await Dependencias.crear(
    // Con la app abierta, el aviso de "transferencia recibida" se muestra como SnackBar.
    alRecibirPush: (titulo, cuerpo) => claveMensajes.currentState?.showSnackBar(
      SnackBar(content: Text(cuerpo.isEmpty ? titulo : '$titulo\n$cuerpo')),
    ),
  );
  runApp(MiniBancoApp(dependencias: dependencias));
  dependencias.sesion.iniciar();
}
