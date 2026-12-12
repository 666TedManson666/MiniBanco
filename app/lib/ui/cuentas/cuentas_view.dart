import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/cuenta.dart';
import '../comun/estado_error.dart';
import '../movimientos/movimientos_view.dart';
import '../sesion/sesion_viewmodel.dart';
import '../transferencia/transferencia_view.dart';
import 'cuentas_viewmodel.dart';

/// Pantalla principal: las cuentas del usuario.
class CuentasView extends StatelessWidget {
  const CuentasView({super.key});

  static Widget conViewModel() => ChangeNotifierProvider(
    create: (context) =>
        CuentasViewModel(repositorio: context.read())..cargar(),
    child: const CuentasView(),
  );

  Future<void> _transferir(BuildContext context, List<Cuenta> cuentas) async {
    final hubo = await Navigator.of(context)
        .push(TransferenciaView.ruta(cuentas));
    if (hubo == true && context.mounted) {
      await context.read<CuentasViewModel>().cargar(); // Saldos actualizados.
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CuentasViewModel>();
    final nombre = context.select<SesionViewModel, String?>(
      (s) => s.nombreUsuario,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${nombre ?? ''}'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<SesionViewModel>().cerrarSesion(),
          ),
        ],
      ),
      floatingActionButton: vm.cuentas.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _transferir(context, vm.cuentas),
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Transferir'),
            ),
      body: RefreshIndicator(
        onRefresh: vm.cargar,
        child: switch (vm) {
          CuentasViewModel(cargando: true, cuentas: []) => const Center(
            child: CircularProgressIndicator(),
          ),
          CuentasViewModel(error: final String error, cuentas: []) =>
            EstadoError(mensaje: error, alReintentar: vm.cargar),
          _ => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              for (final cuenta in vm.cuentas) _TarjetaCuenta(cuenta: cuenta),
            ],
          ),
        },
      ),
    );
  }
}

class _TarjetaCuenta extends StatelessWidget {
  const _TarjetaCuenta({required this.cuenta});

  final Cuenta cuenta;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: const CircleAvatar(child: Icon(Icons.account_balance_wallet)),
        title: Text(cuenta.descripcion),
        subtitle: Text('Saldo disponible', style: estilo.bodySmall),
        trailing: Text(cuenta.saldoFormateado, style: estilo.titleMedium),
        onTap: () => Navigator.of(context).push(MovimientosView.ruta(cuenta)),
      ),
    );
  }
}
