import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/cuenta.dart';
import '../comun/estado_error.dart';
import '../cuentas/cuentas_viewmodel.dart';
import 'transferencia_view.dart';
import 'transferencia_viewmodel.dart';

/// Sección "Transferir": crea el ViewModel del formulario con las cuentas actuales.
class TransferirSeccion extends StatelessWidget {
  const TransferirSeccion({super.key, required this.alCompletar});

  /// Tras una transferencia exitosa (los saldos ya están recargados).
  final VoidCallback alCompletar;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CuentasViewModel>();

    return SafeArea(
      bottom: false,
      child: switch (vm) {
        CuentasViewModel(error: final String error, cuentas: []) => EstadoError(
          mensaje: error,
          alReintentar: vm.cargar,
        ),
        CuentasViewModel(cuentas: []) => const Center(
          child: CircularProgressIndicator(),
        ),
        _ => ChangeNotifierProvider(
          // Cuando cambian los saldos (tras transferir) se crea un formulario nuevo y
          // vacío, con una clave de idempotencia nueva: la siguiente es OTRA transferencia.
          key: ValueKey(_firma(vm.cuentas)),
          create: (context) => TransferenciaViewModel(
            repositorio: context.read(),
            cuentas: vm.cuentas,
          ),
          child: TransferenciaView(
            alCompletar: () async {
              await vm.cargar();
              alCompletar();
            },
          ),
        ),
      },
    );
  }

  static String _firma(List<Cuenta> cuentas) =>
      cuentas.map((c) => '${c.id}:${c.saldoCentavos}').join('|');
}
