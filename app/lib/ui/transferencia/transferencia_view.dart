import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/tema.dart';
import '../../core/dinero.dart';
import '../../data/models/cuenta.dart';
import '../../data/models/transferencia.dart';
import '../inicio/inicio_view.dart';
import 'transferencia_viewmodel.dart';

/// Formulario de transferencia. Necesita un [TransferenciaViewModel] arriba en el árbol
/// (lo pone TransferirSeccion).
class TransferenciaView extends StatefulWidget {
  const TransferenciaView({super.key, required this.alCompletar});

  /// Se llama tras una transferencia exitosa (para refrescar saldos y volver a Inicio).
  final Future<void> Function() alCompletar;

  @override
  State<TransferenciaView> createState() => _TransferenciaViewState();
}

class _TransferenciaViewState extends State<TransferenciaView> {
  final _formulario = GlobalKey<FormState>();
  final _destino = TextEditingController();
  final _monto = TextEditingController();
  final _descripcion = TextEditingController();

  @override
  void dispose() {
    _destino.dispose();
    _monto.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _continuar() async {
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) return;

    final vm = context.read<TransferenciaViewModel>();
    final solicitud = vm.prepararConfirmacion(
      numeroDestino: _destino.text,
      montoTexto: _monto.text,
      descripcion: _descripcion.text,
    );

    final confirmado = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _DialogoConfirmacion(origen: vm.cuentaOrigen!, solicitud: solicitud),
    );
    if (confirmado != true || !mounted) return;

    final resultado = await vm.confirmar();
    if (!mounted) return;

    if (resultado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(vm.error ?? 'No se pudo completar la transferencia.'),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (_) =>
          _DialogoExito(resultado: resultado, moneda: vm.cuentaOrigen!.moneda),
    );
    if (mounted) await widget.alCompletar();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TransferenciaViewModel>();

    return Stack(
      children: [
        Form(
          key: _formulario,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              20,
              0,
              20,
              InicioView.espacioBarra,
            ),
            children: [
              const EncabezadoSeccion(
                subtitulo: 'Envía dinero a otra cuenta',
                titulo: 'Transferir',
              ),
              DropdownButtonFormField<Cuenta>(
                initialValue: vm.cuentaOrigen,
                dropdownColor: ColoresMiniBanco.superficie,
                borderRadius: BorderRadius.circular(16),
                isExpanded: true, // Ocupa el ancho disponible y recorta el texto si no cabe.
                decoration: const InputDecoration(labelText: 'Desde'),
                items: [
                  for (final cuenta in vm.cuentas)
                    DropdownMenuItem(
                      value: cuenta,
                      child: Text(
                        '${cuenta.descripcion} · ${cuenta.saldoFormateado}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: vm.enviando ? null : vm.seleccionarOrigen,
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('transferencia_destino'),
                controller: _destino,
                enabled: !vm.enviando,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 10,
                decoration: const InputDecoration(
                  labelText: 'Cuenta destino',
                  hintText: '0401000003',
                ),
                validator: vm.validarDestino,
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('transferencia_monto'),
                controller: _monto,
                enabled: !vm.enviando,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  prefixText: r'$ ',
                ),
                validator: vm.validarMonto,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descripcion,
                enabled: !vm.enviando,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Descripción (opcional)',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('transferencia_continuar'),
                onPressed: vm.enviando || vm.cuentaOrigen == null
                    ? null
                    : _continuar,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Continuar'),
              ),
            ],
          ),
        ),
        if (vm.enviando) ...[
          const ModalBarrier(dismissible: false, color: Colors.black26),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }
}

/// Último paso antes de mover dinero: el usuario ve exactamente qué va a pasar.
class _DialogoConfirmacion extends StatelessWidget {
  const _DialogoConfirmacion({required this.origen, required this.solicitud});

  final Cuenta origen;
  final SolicitudTransferencia solicitud;

  @override
  Widget build(BuildContext context) {
    final monto = formatearMonto(solicitud.montoCentavos, origen.moneda);
    final estilo = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Confirma la transferencia'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(monto, style: estilo.headlineMedium),
          const SizedBox(height: 12),
          Text('Desde: ${origen.descripcion}'),
          Text('Hacia la cuenta: ${solicitud.numeroCuentaDestino}'),
          if (solicitud.descripcion != null)
            Text('Descripción: ${solicitud.descripcion}'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('transferencia_confirmar'),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Confirmar'),
        ),
      ],
    );
  }
}

class _DialogoExito extends StatelessWidget {
  const _DialogoExito({required this.resultado, required this.moneda});

  final ResultadoTransferencia resultado;
  final String moneda;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(
        Icons.check_circle_rounded,
        color: ColoresMiniBanco.exito,
        size: 56,
      ),
      title: const Text('Transferencia realizada'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${formatearMonto(resultado.montoCentavos, moneda)} a '
            '${enmascararCuenta(resultado.numeroCuentaDestino)}',
          ),
          Text(
            'Nuevo saldo: ${formatearMonto(resultado.saldoOrigenCentavos, moneda)}',
          ),
          const SizedBox(height: 8),
          SelectableText(
            'Referencia: ${resultado.referencia}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Listo'),
        ),
      ],
    );
  }
}
