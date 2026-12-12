import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/dinero.dart';
import '../../data/models/cuenta.dart';
import '../../data/models/movimiento.dart';
import '../comun/estado_error.dart';
import 'movimientos_viewmodel.dart';

final _formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

class MovimientosView extends StatelessWidget {
  const MovimientosView({super.key});

  static Route<void> ruta(Cuenta cuenta) => MaterialPageRoute(
    builder: (_) => ChangeNotifierProvider(
      create: (context) =>
          MovimientosViewModel(repositorio: context.read(), cuenta: cuenta)
            ..cargar(),
      child: const MovimientosView(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MovimientosViewModel>();
    final cuenta = vm.cuenta;

    return Scaffold(
      appBar: AppBar(title: Text(cuenta.descripcion)),
      body: RefreshIndicator(
        onRefresh: vm.cargar,
        child: switch (vm) {
          MovimientosViewModel(cargando: true, movimientos: []) => const Center(
            child: CircularProgressIndicator(),
          ),
          MovimientosViewModel(error: final String error, movimientos: []) =>
            EstadoError(mensaje: error, alReintentar: vm.cargar),
          _ => ListView(
            children: [
              if (vm.desdeCache && vm.actualizadoEn != null)
                MaterialBanner(
                  key: const Key('banner_sin_conexion'),
                  leading: const Icon(Icons.wifi_off),
                  content: Text(
                    'Sin conexión. Mostrando los datos guardados el '
                    '${_formatoFecha.format(vm.actualizadoEn!.toLocal())}.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: vm.cargar,
                      child: const Text('Reintentar'),
                    ),
                  ],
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
    final colores = Theme.of(context).colorScheme;
    final color = movimiento.esCredito ? Colors.green.shade700 : colores.error;
    final signo = movimiento.esCredito ? '+' : '-';

    return ListTile(
      leading: Icon(
        movimiento.esCredito ? Icons.south_west : Icons.north_east,
        color: color,
      ),
      title: Text(movimiento.descripcion),
      subtitle: Text(
        '${_formatoFecha.format(movimiento.fechaUtc.toLocal())} · '
        'Saldo ${formatearMonto(movimiento.saldoPosteriorCentavos, moneda)}',
      ),
      trailing: Text(
        '$signo${formatearMonto(movimiento.montoCentavos, moneda)}',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
