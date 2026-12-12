import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Base SQLite local que funciona como CACHÉ (no como fuente de verdad: esa es la API).
///
/// Guarda los últimos movimientos de cada cuenta para mostrarlos sin conexión.
/// Vive en el almacenamiento privado de la app (otras apps no pueden leerlo), no se
/// respalda (allowBackup=false) y se borra entera al cerrar sesión.
class BaseDatosLocal {
  /// [_fabrica] y [_ruta] solo se pasan en pruebas (SQLite en memoria).
  BaseDatosLocal({this._fabrica, this._ruta});

  static const _version = 1;

  final DatabaseFactory? _fabrica;
  final String? _ruta;
  Future<Database>? _abierta;

  /// Se abre una sola vez, la primera vez que se necesita (perezosa).
  Future<Database> get bd => _abierta ??= _abrir();

  Future<Database> _abrir() async {
    final fabrica = _fabrica ?? databaseFactory;
    final ruta =
        _ruta ?? p.join(await fabrica.getDatabasesPath(), 'minibanco_cache.db');
    return fabrica.openDatabase(
      ruta,
      options: OpenDatabaseOptions(version: _version, onCreate: _crear),
    );
  }

  /// Equivale a la migración "Inicial" de EF Core. Cuando cambie el esquema, se sube
  /// `_version` y se añade `onUpgrade` con los ALTER/CREATE necesarios.
  static Future<void> _crear(Database bd, int version) async {
    await bd.execute('''
      CREATE TABLE movimientos (
        id                        INTEGER PRIMARY KEY,
        cuenta_id                 INTEGER NOT NULL,
        fecha_utc                 TEXT    NOT NULL,
        es_credito                INTEGER NOT NULL,
        monto_centavos            INTEGER NOT NULL,
        saldo_posterior_centavos  INTEGER NOT NULL,
        descripcion               TEXT    NOT NULL
      )''');
    await bd.execute(
      'CREATE INDEX ix_movimientos_cuenta_fecha ON movimientos (cuenta_id, fecha_utc DESC)',
    );
    // Cuándo se actualizó por última vez la caché de cada cuenta (para mostrarlo al usuario).
    await bd.execute('''
      CREATE TABLE sincronizacion (
        cuenta_id        INTEGER PRIMARY KEY,
        actualizado_utc  TEXT NOT NULL
      )''');
  }

  Future<void> cerrar() async {
    final abierta = _abierta;
    _abierta = null;
    if (abierta != null) await (await abierta).close();
  }
}
