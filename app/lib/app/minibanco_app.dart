import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../ui/comun/vidrio.dart';
import '../ui/inicio/inicio_view.dart';
import '../ui/login/login_view.dart';
import '../ui/sesion/sesion_viewmodel.dart';
import 'dependencias.dart';
import 'tema.dart';

/// Permiten mostrar mensajes y navegar desde fuera de un BuildContext (p. ej. al expirar la sesión).
final claveMensajes = GlobalKey<ScaffoldMessengerState>();
final claveNavegador = GlobalKey<NavigatorState>();

class MiniBancoApp extends StatelessWidget {
  const MiniBancoApp({super.key, required this.dependencias});

  final Dependencias dependencias;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: dependencias.providers,
      // Cualquier toque en cualquier pantalla cuenta como actividad (reinicia el contador
      // de inactividad). "translucent" deja pasar el toque al widget que está debajo.
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => dependencias.sesion.registrarActividad(),
        child: MaterialApp(
          title: 'MiniBanco',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: claveMensajes,
          navigatorKey: claveNavegador,
          theme: TemaMiniBanco.oscuro,
          themeMode: ThemeMode.dark,
          // Iconos claros en la barra de estado y barras del sistema transparentes,
          // para que el fondo azul llegue de borde a borde.
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: Colors.transparent,
            ),
            child: child!,
          ),
          home: const RaizSesion(),
        ),
      ),
    );
  }
}

/// Decide qué se ve según el estado de la sesión.
class RaizSesion extends StatefulWidget {
  const RaizSesion({super.key});

  @override
  State<RaizSesion> createState() => _RaizSesionState();
}

class _RaizSesionState extends State<RaizSesion> {
  late final SesionViewModel _sesion = context.read<SesionViewModel>();
  late final AppLifecycleListener _cicloDeVida;

  @override
  void initState() {
    super.initState();
    _sesion.addListener(_alCambiarSesion);
    // Equivale a OnSleep/OnResume de MAUI: la app se oculta o vuelve a verse.
    _cicloDeVida = AppLifecycleListener(
      onHide: () => _sesion.alOcultarApp(),
      onShow: _sesion.alMostrarApp,
    );
  }

  @override
  void dispose() {
    _cicloDeVida.dispose();
    _sesion.removeListener(_alCambiarSesion);
    super.dispose();
  }

  void _alCambiarSesion() {
    if (_sesion.estado != EstadoSesion.noAutenticado) return;
    // Al cerrar sesión, cerramos cualquier pantalla abierta (movimientos, transferencia...).
    claveNavegador.currentState?.popUntil((ruta) => ruta.isFirst);
    final aviso = _sesion.aviso;
    if (aviso != null) {
      claveMensajes.currentState?.showSnackBar(SnackBar(content: Text(aviso)));
      _sesion.avisoMostrado();
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.select<SesionViewModel, EstadoSesion>(
      (s) => s.estado,
    );
    return switch (estado) {
      EstadoSesion.cargando => const Scaffold(
        body: FondoMiniBanco(child: Center(child: CircularProgressIndicator())),
      ),
      EstadoSesion.noAutenticado => LoginView.conViewModel(),
      EstadoSesion.autenticado => InicioView.conViewModel(),
    };
  }
}
