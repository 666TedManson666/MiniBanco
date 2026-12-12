import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/tema.dart';
import '../../core/dinero.dart';
import '../../data/models/cuenta.dart';
import '../comun/estado_error.dart';
import '../comun/vidrio.dart';
import '../cuentas/cuentas_viewmodel.dart';
import '../sesion/sesion_viewmodel.dart';
import 'inicio_view.dart';

/// Sección "Inicio": saldo total, accesos rápidos y las cuentas.
class ResumenView extends StatelessWidget {
  const ResumenView({
    super.key,
    required this.alVerCuenta,
    required this.alTransferir,
  });

  final ValueChanged<Cuenta> alVerCuenta;
  final VoidCallback alTransferir;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CuentasViewModel>();
    final nombre =
        context.select<SesionViewModel, String?>((s) => s.nombreUsuario) ?? '';

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: vm.cargar,
        child: switch (vm) {
          CuentasViewModel(cargando: true, cuentas: []) => const Center(
            child: CircularProgressIndicator(),
          ),
          CuentasViewModel(error: final String error, cuentas: []) =>
            EstadoError(mensaje: error, alReintentar: vm.cargar),
          _ => ListView(
            padding: const EdgeInsets.only(bottom: InicioView.espacioBarra),
            children: [
              EncabezadoSeccion(
                subtitulo: 'Hola,',
                titulo: _primerNombre(nombre),
                accion: _Avatar(nombre: nombre),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _TarjetaSaldo(
                  cuentas: vm.cuentas,
                  alTransferir: alTransferir,
                ),
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Tus cuentas',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 12),
              for (final cuenta in vm.cuentas)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: _TarjetaCuenta(
                    cuenta: cuenta,
                    alTocar: () => alVerCuenta(cuenta),
                  ),
                ),
            ],
          ),
        },
      ),
    );
  }

  static String _primerNombre(String nombre) =>
      nombre.trim().split(' ').firstOrNull ?? '';
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.nombre});

  final String nombre;

  @override
  Widget build(BuildContext context) {
    final iniciales = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return PanelVidrio(
      radio: 24,
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: Text(
            iniciales,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _TarjetaSaldo extends StatelessWidget {
  const _TarjetaSaldo({required this.cuentas, required this.alTransferir});

  final List<Cuenta> cuentas;
  final VoidCallback alTransferir;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    // Solo sumamos si todas las cuentas son de la misma moneda (sumar USD con EUR no tiene sentido).
    final monedas = cuentas.map((c) => c.moneda).toSet();
    final total = monedas.length == 1
        ? formatearMonto(
            cuentas.fold(0, (suma, c) => suma + c.saldoCentavos),
            monedas.single,
          )
        : '—';

    return PanelVidrio(
      radio: 28,
      intensidad: 1.3,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Saldo total',
            style: texto.bodyMedium?.copyWith(
              color: ColoresMiniBanco.textoSuave,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            total,
            key: const Key('saldo_total'),
            style: texto.displaySmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${cuentas.length} ${cuentas.length == 1 ? 'cuenta' : 'cuentas'}',
            style: texto.bodySmall?.copyWith(
              color: ColoresMiniBanco.textoSuave,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: alTransferir,
            icon: const Icon(Icons.swap_horiz_rounded),
            label: const Text('Transferir'),
          ),
        ],
      ),
    );
  }
}

class _TarjetaCuenta extends StatelessWidget {
  const _TarjetaCuenta({required this.cuenta, required this.alTocar});

  final Cuenta cuenta;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final esAhorro = cuenta.tipo == 'Ahorro';
    return Material(
      color: Colors.white.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    colors: esAhorro
                        ? [ColoresMiniBanco.primario, ColoresMiniBanco.acento]
                        : [ColoresMiniBanco.violeta, ColoresMiniBanco.primario],
                  ),
                ),
                child: Icon(
                  esAhorro
                      ? Icons.savings_rounded
                      : Icons.account_balance_wallet_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cuenta.tipo,
                      style: texto.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      cuenta.numeroEnmascarado,
                      style: texto.bodySmall?.copyWith(
                        color: ColoresMiniBanco.textoSuave,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                cuenta.saldoFormateado,
                style: texto.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                color: ColoresMiniBanco.textoSuave,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
