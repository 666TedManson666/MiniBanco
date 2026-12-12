import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';

enum EstadoSesion { cargando, noAutenticado, autenticado }

/// Estado global de la sesión. La raíz de la app lo escucha para decidir
/// si muestra el login o el contenido. Equivale a un servicio singleton
/// con INotifyPropertyChanged en MAUI.
class SesionViewModel extends ChangeNotifier {
  SesionViewModel({required this._auth});

  final AuthRepository _auth;
  final _alCerrarSesion = <Future<void> Function()>[];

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

  Future<void> iniciar() async {
    final nombre = await _auth.restaurarSesion();
    if (nombre == null) {
      _cambiar(EstadoSesion.noAutenticado);
    } else {
      sesionIniciada(nombre);
    }
  }

  void sesionIniciada(String nombre) {
    _nombreUsuario = nombre;
    _aviso = null;
    _cambiar(EstadoSesion.autenticado);
  }

  Future<void> cerrarSesion({String? aviso}) async {
    if (_estado != EstadoSesion.autenticado) return;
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

  void _cambiar(EstadoSesion nuevo) {
    _estado = nuevo;
    notifyListeners();
  }
}
