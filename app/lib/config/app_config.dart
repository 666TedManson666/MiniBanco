import 'package:flutter/foundation.dart';

/// Configuración que llega en tiempo de compilación con `--dart-define`.
/// Nada de esto es secreto, pero tampoco se escribe a mano en el código:
/// cada entorno (tu PC, CI, producción) pasa sus propios valores.
class AppConfig {
  const AppConfig._();

  /// URL base de la API. Por defecto, la de tu PC vista desde el emulador Android
  /// (10.0.2.2 es el "localhost" del equipo anfitrión).
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://10.0.2.2:7237',
  );

  /// Huella SHA-256 del certificado HTTPS de desarrollo de .NET (`dotnet dev-certs`).
  /// Solo se usa en modo debug para confiar en ESE certificado concreto (no en cualquiera).
  static const devCertSha256 = String.fromEnvironment('DEV_CERT_SHA256');

  /// Minutos sin interacción antes de cerrar la sesión.
  static const minutosInactividad = int.fromEnvironment(
    'MINUTOS_INACTIVIDAD',
    defaultValue: 5,
  );

  static Duration get tiempoInactividad =>
      Duration(minutes: minutosInactividad);

  /// Falla al arrancar si una compilación de release no trae una URL HTTPS explícita.
  static void validar() {
    if (!apiBaseUrl.startsWith('https://')) {
      throw StateError('API_BASE_URL debe usar HTTPS: $apiBaseUrl');
    }
    if (kReleaseMode && !const bool.hasEnvironment('API_BASE_URL')) {
      throw StateError(
        'En release es obligatorio --dart-define=API_BASE_URL=...',
      );
    }
  }
}
