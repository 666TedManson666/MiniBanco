import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../data/models/tokens.dart';

/// Guarda los tokens en el almacenamiento seguro del sistema:
/// en Android, cifrados con AES-GCM y una clave protegida por el Android Keystore
/// (hardware cuando el teléfono lo tiene). NUNCA en SharedPreferences ni en SQLite.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? almacen])
    : _almacen =
          almacen ?? const FlutterSecureStorage(aOptions: AndroidOptions());

  final FlutterSecureStorage _almacen;

  static const _claveTokens = 'tokens';
  static const _claveUltimaActividad = 'ultima_actividad';

  // Copia en memoria para no descifrar en cada petición HTTP.
  Tokens? _cache;
  bool _cargado = false;

  Future<Tokens?> leer() async {
    if (_cargado) return _cache;
    final json = await _almacen.read(key: _claveTokens);
    _cache = json == null
        ? null
        : Tokens.fromJson(jsonDecode(json) as Map<String, dynamic>);
    _cargado = true;
    return _cache;
  }

  Future<void> guardar(Tokens tokens) async {
    await _almacen.write(key: _claveTokens, value: jsonEncode(tokens.toJson()));
    _cache = tokens;
    _cargado = true;
  }

  Future<void> borrar() async {
    await _almacen.delete(key: _claveTokens);
    await _almacen.delete(key: _claveUltimaActividad);
    _cache = null;
    _cargado = true;
  }

  Future<DateTime?> leerUltimaActividad() async {
    final valor = await _almacen.read(key: _claveUltimaActividad);
    return valor == null ? null : DateTime.tryParse(valor);
  }

  Future<void> guardarUltimaActividad(DateTime momento) => _almacen.write(
    key: _claveUltimaActividad,
    value: momento.toUtc().toIso8601String(),
  );
}
