import 'package:flutter_test/flutter_test.dart';
import 'package:minibanco/data/local/base_datos_local.dart';
import 'package:minibanco/data/local/movimientos_local_data_source.dart';
import 'package:minibanco/data/models/movimiento.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Pruebas contra SQLite REAL (en memoria) gracias a sqflite_common_ffi: así validamos
/// el SQL de verdad, igual que las pruebas de la API usan un SQL Server real.
void main() {
  late BaseDatosLocal base;
  late MovimientosLocalDataSource local;
  final ahora = DateTime.utc(2026, 12, 11, 15);

  setUpAll(sqfliteFfiInit);

  setUp(() {
    base = BaseDatosLocal(
      fabrica: databaseFactoryFfi,
      ruta: inMemoryDatabasePath,
    );
    local = MovimientosLocalDataSource(base);
  });

  tearDown(() => base.cerrar());

  Movimiento mov(int id, int cuentaId, int dia, {bool credito = false}) =>
      Movimiento(
        id: id,
        cuentaId: cuentaId,
        fechaUtc: DateTime.utc(2026, 12, dia, 9, 30),
        esCredito: credito,
        montoCentavos: 1050,
        saldoPosteriorCentavos: 100000 - id,
        descripcion: 'Movimiento $id',
      );

  test('una cuenta nunca guardada devuelve null', () async {
    expect(await local.leer(1), isNull);
  });

  test('guarda y lee los movimientos sin perder datos, del más reciente al más antiguo', () async {
    await local.reemplazar(1, [
      mov(1, 1, 1, credito: true),
      mov(2, 1, 5),
    ], ahora);

    final enCache = (await local.leer(1))!;

    expect(enCache.actualizadoUtc, ahora);
    expect(enCache.movimientos.map((m) => m.id), [2, 1]);
    final credito = enCache.movimientos.last;
    expect(credito.esCredito, isTrue);
    expect(credito.montoCentavos, 1050);
    expect(credito.saldoPosteriorCentavos, 99999);
    expect(credito.fechaUtc, DateTime.utc(2026, 12, 1, 9, 30));
    expect(credito.descripcion, 'Movimiento 1');
  });

  test(
    'reemplazar sustituye la caché de ESA cuenta y no toca las demás',
    () async {
      await local.reemplazar(1, [mov(1, 1, 1), mov(2, 1, 2)], ahora);
      await local.reemplazar(2, [mov(3, 2, 3)], ahora);

      await local.reemplazar(1, [
        mov(4, 1, 4),
      ], ahora.add(const Duration(hours: 1)));

      expect((await local.leer(1))!.movimientos.map((m) => m.id), [4]);
      expect((await local.leer(2))!.movimientos.map((m) => m.id), [3]);
    },
  );

  test(
    'una cuenta que hoy no tiene movimientos queda en caché como lista vacía',
    () async {
      await local.reemplazar(1, const [], ahora);

      final enCache = await local.leer(1);

      expect(enCache, isNotNull);
      expect(enCache!.movimientos, isEmpty);
    },
  );

  test('borrarTodo elimina los datos de todas las cuentas', () async {
    await local.reemplazar(1, [mov(1, 1, 1)], ahora);
    await local.reemplazar(2, [mov(2, 2, 2)], ahora);

    await local.borrarTodo();

    expect(await local.leer(1), isNull);
    expect(await local.leer(2), isNull);
  });
}
