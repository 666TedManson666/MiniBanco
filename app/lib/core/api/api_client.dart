import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';

import '../../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

/// Construye los dos clientes HTTP de la app:
/// - [dio]: añade el access token y renueva la sesión automáticamente.
/// - [dioSinAuth]: para login/refresh/logout y para reintentar (evita bucles).
class ApiClient {
  ApiClient({
    required TokenStorage tokens,
    String baseUrl = AppConfig.apiBaseUrl,
    HttpClientAdapter? adaptador,
  }) {
    final opciones = BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    );
    final adaptadorHttp =
        adaptador ?? IOHttpClientAdapter(createHttpClient: _crearHttpClient);

    dioSinAuth = Dio(opciones)..httpClientAdapter = adaptadorHttp;
    dio = Dio(opciones)..httpClientAdapter = adaptadorHttp;
    dio.interceptors.add(
      AuthInterceptor(
        tokens: tokens,
        dioReintento: dioSinAuth,
        alExpirarSesion: () => alExpirarSesion?.call(),
      ),
    );
  }

  late final Dio dio;
  late final Dio dioSinAuth;

  /// Lo asigna la sesión: se llama cuando el refresh token ya no sirve.
  VoidCallback? alExpirarSesion;

  /// HTTPS de desarrollo sin desactivar la validación de certificados:
  /// en debug aceptamos ÚNICAMENTE el certificado cuya huella SHA-256 pasaste con
  /// --dart-define=DEV_CERT_SHA256=... En release este callback ni siquiera existe.
  static HttpClient _crearHttpClient() {
    final cliente = HttpClient();
    final huellaEsperada = AppConfig.devCertSha256
        .replaceAll(':', '')
        .toLowerCase();
    if (kDebugMode && huellaEsperada.isNotEmpty) {
      cliente.badCertificateCallback = (certificado, host, puerto) =>
          sha256.convert(certificado.der).toString() == huellaEsperada;
    }
    return cliente;
  }
}
