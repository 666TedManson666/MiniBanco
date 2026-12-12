import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../config/app_config.dart';
import '../../data/repositories/auth_repository.dart';

enum EstadoSesion { cargando, noAutenticado, autenticado }

/// Estado global de la sesión. La raíz de la app lo escucha para decidir
/// si muestra el login o el contenido. Equivale a un servicio singleton
/// con INotifyPropertyChanged en MAUI.
///
/// También aplica el cierre por inactividad:
/// - Con la app abierta: un temporizador que se reinicia con cada toque.
/// - Con la app en segundo plano: Android pausa los temporizadores de Dart, así que
///   al volver comparamos la hora actual con la última actividad registrada.
/// - Con la app cerrada: la última actividad se guarda cifrada y se revisa al abrir.
class SesionViewModel extends ChangeNotifier {
  SesionViewModel({
    required this._auth,
    Duration? tiempoInactividad,
    DateTime Function()? reloj,
  }) : tiempoInactividad = tiempoInactividad ?? AppConfig.tiempoInactividad,
       _reloj = reloj ?? DateTime.now;

  static const avisoInactividad = 'Cerramos tu sesión por inactividad.';

  final AuthRepository _auth;
  final DateTime Function() _reloj;
  final Duration tiempoInactividad;
  final _alCerrarSesion = <Future<void> Function()>[];

  Timer? _temporizador;
  DateTime? _ultimaActividad;

  EstadoSesion _estado = EstadoSesion.cargando;
  EstadoSesion get estado => _estado;

  String? _nombreUsuario;
  String? get nombreUsuario => _nombreUsuario;

  /// Mensaje para el usuario tras un cierre automático ("tu sesión expiró"...).
  String? _aviso;
  String? get aviso => _aviso;

  /// Otras piezas (caché, notificaciones) se suscriben para limpiar sus datos al salir.
  void alCerrarSesion(Future<void> Function() accion) =>
      _alCerrarSesion.add(accion);

  /// Al abrir la app.
  Future<void> iniciar() async {
    final nombre = await _auth.restaurarSesion();
    if (nombre == null) {
      _cambiar(EstadoSesion.noAutenticado);
      return;
    }

    final ultima = await _auth.leerUltimaActividad();
    if (ultima == null || _expiro(ultima)) {
      // Hay tokens, pero la app quedó cerrada más tiempo del permitido.
      _estado = EstadoSesion
          .autenticado; // Para que cerrarSesion haga la limpieza completa.
      await cerrarSesion(aviso: avisoInactividad);
      return;
    }
    sesionIniciada(nombre);
  }

  void sesionIniciada(String nombre) {
    _nombreUsuario = nombre;
    _aviso = null;
    _cambiar(EstadoSesion.autenticado);
    registrarActividad();
  }

  /// La raíz de la app la llama en cada toque de pantalla.
  void registrarActividad() {
    if (_estado != EstadoSesion.autenticado) return;
    _ultimaActividad = _reloj();
    _temporizador?.cancel();
    _temporizador = Timer(
      tiempoInactividad,
      () => cerrarSesion(aviso: avisoInactividad),
    );
  }

  /// La app pasa a segundo plano: guardamos cuándo fue la última actividad.
  Future<void> alOcultarApp() async {
    final ultima = _ultimaActividad;
    if (_estado == EstadoSesion.autenticado && ultima != null) {
      await _auth.guardarUltimaActividad(ultima);
    }
  }

  /// La app vuelve a primer plano: ¿pasó demasiado tiempo fuera?
  void alMostrarApp() {
    final ultima = _ultimaActividad;
    if (_estado != EstadoSesion.autenticado || ultima == null) return;
    if (_expiro(ultima)) {
      cerrarSesion(aviso: avisoInactividad);
    } else {
      // El temporizador pudo quedar desfasado mientras estaba pausado: lo rearmamos
      // con el tiempo que realmente queda.
      _temporizador?.cancel();
      _temporizador = Timer(
        tiempoInactividad - _reloj().difference(ultima),
        () => cerrarSesion(aviso: avisoInactividad),
      );
    }
  }

  Future<void> cerrarSesion({String? aviso}) async {
    if (_estado != EstadoSesion.autenticado) return;
    _temporizador?.cancel();
    _temporizador = null;
    _ultimaActividad = null;
    _aviso = aviso;
    _nombreUsuario = null;
    _cambiar(EstadoSesion.noAutenticado); // La UI vuelve al login de inmediato.

    await _auth.cerrarSesion();
    for (final accion in _alCerrarSesion) {
      try {
        await accion();
      } catch (e) {
        debugPrint('Error limpiando al cerrar sesión: $e');
      }
    }
  }

  /// La llama el interceptor HTTP cuando el refresh token ya no es válido.
  void sesionExpirada() =>
      cerrarSesion(aviso: 'Tu sesión expiró. Vuelve a ingresar.');

  void avisoMostrado() => _aviso = null;

  bool _expiro(DateTime ultima) =>
      _reloj().difference(ultima) >= tiempoInactividad;

  void _cambiar(EstadoSesion nuevo) {
    _estado = nuevo;
    notifyListeners();
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    super.dispose();
  }
}
