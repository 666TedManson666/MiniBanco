import 'package:sqflite/sqflite.dart';

import '../models/movimiento.dart';
import 'base_datos_local.dart';

typedef MovimientosEnCache = ({
  List<Movimiento> movimientos,
  DateTime actualizadoUtc,
});

/// Acceso a la tabla `movimientos` de SQLite. Es el "DAO" de la caché.
class MovimientosLocalDataSource {
  MovimientosLocalDataSource(this._base);

  final BaseDatosLocal _base;

  /// Sustituye la caché de una cuenta por lo último que devolvió la API.
  /// En una transacción: si algo falla a mitad, no queda una caché a medias.
  Future<void> reemplazar(
    int cuentaId,
    List<Movimiento> movimientos,
    DateTime actualizadoUtc,
  ) async {
    final bd = await _base.bd;
    await bd.transaction((tx) async {
      await tx.delete(
        'movimientos',
        where: 'cuenta_id = ?',
        whereArgs: [cuentaId],
      );
      final lote = tx.batch();
      for (final movimiento in movimientos) {
        lote.insert(
          'movimientos',
          movimiento.aFila(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      lote.insert('sincronizacion', {
        'cuenta_id': cuentaId,
        'actualizado_utc': actualizadoUtc.toUtc().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await lote.commit(noResult: true);
    });
  }

  /// null si esa cuenta nunca se guardó en caché.
  Future<MovimientosEnCache?> leer(int cuentaId) async {
    final bd = await _base.bd;
    final sincronizacion = await bd.query(
      'sincronizacion',
      where: 'cuenta_id = ?',
      whereArgs: [cuentaId],
    );
    if (sincronizacion.isEmpty) return null;

    final filas = await bd.query(
      'movimientos',
      where: 'cuenta_id = ?',
      whereArgs: [
        cuentaId,
      ], // Parámetros "?": nunca concatenar valores en el SQL.
      orderBy: 'fecha_utc DESC, id DESC',
    );
    return (
      movimientos: filas.map(Movimiento.fromFila).toList(),
      actualizadoUtc: DateTime.parse(
        sincronizacion.first['actualizado_utc']! as String,
      ),
    );
  }

  /// Al cerrar sesión: los datos de un usuario no deben quedar para el siguiente.
  Future<void> borrarTodo() async {
    final bd = await _base.bd;
    await bd.transaction((tx) async {
      await tx.delete('movimientos');
      await tx.delete('sincronizacion');
    });
  }
}
