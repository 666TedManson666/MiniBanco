import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Notificaciones push. Interfaz para que la app funcione igual sin Firebase configurado
/// (y para poder probar el resto sin depender del SDK).
abstract interface class ServicioPush {
  /// Firebase Installation ID de este teléfono, si ya se registró.
  String? get fid;

  /// Tras iniciar sesión: pide permiso y registra el teléfono en el servidor.
  Future<void> activar();

  /// Al cerrar sesión: este teléfono deja de recibir avisos.
  Future<void> desactivar();
}

/// Cuando no hay `google-services.json`: no hace nada.
class PushDesactivado implements ServicioPush {
  @override
  String? get fid => null;

  @override
  Future<void> activar() async {}

  @override
  Future<void> desactivar() async {}
}

/// Implementación real con Firebase Cloud Messaging.
///
/// Usa la API actual de FCM basada en FID (`register` / `onRegistered`); los antiguos
/// `getToken` / `onTokenRefresh` están obsoletos en firebase_messaging 17.
class PushFirebase implements ServicioPush {
  PushFirebase({
    required this._registrarEnServidor,
    required this._alRecibirEnPrimerPlano,
  });

  /// Intenta iniciar Firebase. Sin configuración devuelve [PushDesactivado].
  static Future<ServicioPush> crear({
    required Future<void> Function(String fid) registrarEnServidor,
    required void Function(String titulo, String cuerpo) alRecibirEnPrimerPlano,
  }) async {
    try {
      await Firebase.initializeApp();
      return PushFirebase(
        registrarEnServidor: registrarEnServidor,
        alRecibirEnPrimerPlano: alRecibirEnPrimerPlano,
      );
    } catch (e) {
      debugPrint('Push desactivado: Firebase no está configurado ($e)');
      return PushDesactivado();
    }
  }

  final Future<void> Function(String fid) _registrarEnServidor;
  final void Function(String titulo, String cuerpo) _alRecibirEnPrimerPlano;
  final _suscripciones = <StreamSubscription<Object?>>[];
  String? _fid;
  bool _activo = false;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  @override
  String? get fid => _fid;

  @override
  Future<void> activar() async {
    if (_activo) return; // Idempotente: la sesión puede notificar varias veces.
    _activo = true;
    try {
      // Android 13+: el usuario debe aceptar el permiso de notificaciones.
      await _fcm.requestPermission();

      _suscripciones
        ..add(_fcm.onRegistered.listen(_alRegistrarse))
        // Con la app ABIERTA, Android no muestra la notificación: la mostramos nosotros.
        // Con la app en segundo plano o cerrada, la muestra el sistema automáticamente.
        ..add(
          FirebaseMessaging.onMessage.listen((m) {
            final n = m.notification;
            if (n != null) _alRecibirEnPrimerPlano(n.title ?? '', n.body ?? '');
          }),
        );
      await _fcm.register();
    } catch (e) {
      // Nunca bloquea el uso de la app.
      debugPrint('No se pudo activar push: $e');
    }
  }

  Future<void> _alRegistrarse(String fid) async {
    _fid = fid;
    try {
      await _registrarEnServidor(fid);
    } catch (e) {
      debugPrint('No se pudo registrar el dispositivo en la API: $e');
    }
  }

  @override
  Future<void> desactivar() async {
    if (!_activo) return;
    _activo = false;
    for (final s in _suscripciones) {
      await s.cancel();
    }
    _suscripciones.clear();
    _fid = null;
    try {
      // Aunque el servidor no se enterase (sin red), FCM ya no entregará avisos a este FID
      // y la API lo borrará al recibir "Unregistered".
      await _fcm.unregister();
    } catch (e) {
      debugPrint('No se pudo dar de baja en FCM: $e');
    }
  }
}
