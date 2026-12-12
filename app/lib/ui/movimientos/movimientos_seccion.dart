import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/tema.dart';
import '../../core/dinero.dart';
import '../../data/models/cuenta.dart';
import '../../data/models/movimiento.dart';
import '../comun/estado_error.dart';
import '../cuentas/cuentas_viewmodel.dart';
import '../inicio/inicio_view.dart';
import 'movimientos_viewmodel.dart';

final _formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

/// Sección "Movimientos": elige una cuenta y ve su historial.
class MovimientosSeccion extends StatelessWidget {
  const MovimientosSeccion({
    super.key,
    required this.cuentaId,
    required this.alCambiarCuenta,
  });

  /// Cuenta elegida (null = la primera).
  final int? cuentaId;
  final ValueChanged<int> alCambiarCuenta;

  @override
  Widget build(BuildContext context) {
    final cuentas = context.select<CuentasViewModel, List<Cuenta>>(
      (vm) => vm.cuentas,
    );

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const EncabezadoSeccion(titulo: 'Movimientos'),
          if (cuentas.isEmpty)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else ...[
            _SelectorCuenta(
              cuentas: cuentas,
              seleccionada: _seleccionada(cuentas),
              alCambiar: alCambiarCuenta,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ChangeNotifierProvider(
                // La clave incluye el saldo: si una transferencia lo cambia, el
                // ViewModel se recrea y los movimientos se vuelven a pedir.
                key: ValueKey((
                  _seleccionada(cuentas).id,
                  _seleccionada(cuentas).saldoCentavos,
                )),
                create: (context) => MovimientosViewModel(
                  repositorio: context.read(),
                  cuenta: _seleccionada(cuentas),
                )..cargar(),
                child: const _ListaMovimientos(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Cuenta _seleccionada(List<Cuenta> cuentas) =>
      cuentas.where((c) => c.id == cuentaId).firstOrNull ?? cuentas.first;
}

class _SelectorCuenta extends StatelessWidget {
  const _SelectorCuenta({
    required this.cuentas,
    required this.seleccionada,
    required this.alCambiar,
  });

  final List<Cuenta> cuentas;
  final Cuenta seleccionada;
  final ValueChanged<int> alCambiar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: cuentas.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final cuenta = cuentas[i];
          return ChoiceChip(
            label: Text(cuenta.descripcion),
            selected: cuenta.id == seleccionada.id,
            onSelected: (_) => alCambiar(cuenta.id),
          );
        },
      ),
    );
  }
}

class _ListaMovimientos extends StatelessWidget {
  const _ListaMovimientos();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MovimientosViewModel>();
    final cuenta = vm.cuenta;

    return RefreshIndicator(
      onRefresh: vm.cargar,
      child: switch (vm) {
        MovimientosViewModel(cargando: true, movimientos: []) => const Center(
          child: CircularProgressIndicator(),
        ),
        MovimientosViewModel(error: final String error, movimientos: []) =>
          EstadoError(mensaje: error, alReintentar: vm.cargar),
        _ => ListView(
          padding: const EdgeInsets.fromLTRB(
            20,
            8,
            20,
            InicioView.espacioBarra,
          ),
          children: [
            _SaldoCuenta(cuenta: cuenta),
            if (vm.desdeCache && vm.actualizadoEn != null)
              _AvisoSinConexion(
                actualizadoEn: vm.actualizadoEn!,
                alReintentar: vm.cargar,
              ),
            if (vm.movimientos.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Esta cuenta aún no tiene movimientos.',
                  textAlign: TextAlign.center,
                ),
              ),
            for (final movimiento in vm.movimientos)
              _FilaMovimiento(movimiento: movimiento, moneda: cuenta.moneda),
          ],
        ),
      },
    );
  }
}

class _SaldoCuenta extends StatelessWidget {
  const _SaldoCuenta({required this.cuenta});

  final Cuenta cuenta;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Saldo disponible',
              overflow: TextOverflow.ellipsis,
              style: texto.bodyMedium?.copyWith(
                color: ColoresMiniBanco.textoSuave,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            cuenta.saldoFormateado,
            style: texto.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _AvisoSinConexion extends StatelessWidget {
  const _AvisoSinConexion({
    required this.actualizadoEn,
    required this.alReintentar,
  });

  final DateTime actualizadoEn;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('banner_sin_conexion'),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: Colors.amber),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Sin conexión. Mostrando los datos guardados el '
              '${_formatoFecha.format(actualizadoEn.toLocal())}.',
            ),
          ),
          TextButton(onPressed: alReintentar, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}

class _FilaMovimiento extends StatelessWidget {
  const _FilaMovimiento({required this.movimiento, required this.moneda});

  final Movimiento movimiento;
  final String moneda;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final color = movimiento.esCredito
        ? ColoresMiniBanco.exito
        : ColoresMiniBanco.peligro;
    final signo = movimiento.esCredito ? '+' : '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              movimiento.esCredito
                  ? Icons.south_west_rounded
                  : Icons.north_east_rounded,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movimiento.descripcion,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: texto.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                ),
                Text(
                  '${_formatoFecha.format(movimiento.fechaUtc.toLocal())} · '
                  'Saldo ${formatearMonto(movimiento.saldoPosteriorCentavos, moneda)}',
                  style: texto.bodySmall?.copyWith(
                    color: ColoresMiniBanco.textoSuave,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$signo${formatearMonto(movimiento.montoCentavos, moneda)}',
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
