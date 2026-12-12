import 'package:dio/dio.dart';

/// Error de la API ya traducido a algo que la interfaz puede mostrar.
/// Los ViewModels nunca ven `DioException`: así la UI no depende de la librería HTTP.
class ApiException implements Exception {
  const ApiException(
    this.mensaje, {
    this.codigoEstado,
    this.sinConexion = false,
  });

  final String mensaje;
  final int? codigoEstado;

  /// true si ni siquiera llegamos al servidor (sin red, timeout...).
  /// Es el caso en que conviene usar la caché local o reintentar.
  final bool sinConexion;

  factory ApiException.desde(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const ApiException(
          'Sin conexión con el servidor.',
          sinConexion: true,
        );
      case DioExceptionType.badCertificate:
        return const ApiException(
          'El certificado del servidor no es de confianza.',
        );
      case DioExceptionType.badResponse:
        final codigo = e.response?.statusCode;
        final datos = e.response?.data;
        // La API responde ProblemDetails (RFC 9457): el mensaje viene en "title".
        final titulo = datos is Map ? datos['title'] as String? : null;
        return ApiException(
          titulo ?? 'Error del servidor ($codigo).',
          codigoEstado: codigo,
        );
      case DioExceptionType.cancel:
        return const ApiException('Operación cancelada.');
      case DioExceptionType.unknown:
        return const ApiException(
          'Error inesperado de red.',
          sinConexion: true,
        );
    }
  }

  @override
  String toString() => 'ApiException($codigoEstado): $mensaje';
}
