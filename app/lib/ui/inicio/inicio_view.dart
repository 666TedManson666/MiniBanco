import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/cuenta.dart';
import '../comun/vidrio.dart';
import '../cuentas/cuentas_viewmodel.dart';
import '../movimientos/movimientos_seccion.dart';
import '../perfil/perfil_view.dart';
import '../transferencia/transferencia_seccion.dart';
import 'barra_vidrio.dart';
import 'resumen_view.dart';

/// Pantalla principal tras el login: cuatro secciones que se pueden deslizar
/// (PageView) o elegir en la barra de vidrio.
///
/// Las cuentas se cargan UNA vez aquí y las comparten las secciones (Inicio,
/// Movimientos y Transferir), así todas ven los mismos saldos.
class InicioView extends StatefulWidget {
  const InicioView({super.key});

  static Widget conViewModel() => ChangeNotifierProvider(
    create: (context) =>
        CuentasViewModel(repositorio: context.read())..cargar(),
    child: const InicioView(),
  );

  static const secciones = [
    SeccionBarra(
      icono: Icons.home_outlined,
      iconoActivo: Icons.home_rounded,
      etiqueta: 'Inicio',
    ),
    SeccionBarra(
      icono: Icons.receipt_long_outlined,
      iconoActivo: Icons.receipt_long_rounded,
      etiqueta: 'Movimientos',
    ),
    SeccionBarra(
      icono: Icons.swap_horiz_rounded,
      iconoActivo: Icons.swap_horizontal_circle_rounded,
      etiqueta: 'Transferir',
    ),
    SeccionBarra(
      icono: Icons.person_outline_rounded,
      iconoActivo: Icons.person_rounded,
      etiqueta: 'Perfil',
    ),
  ];

  /// Espacio libre al final de cada lista para que nada quede tapado por la barra.
  static const espacioBarra = BarraVidrio.alto + 48;

  @override
  State<InicioView> createState() => _InicioViewState();
}

class _InicioViewState extends State<InicioView> {
  final _paginas = PageController();
  int? _cuentaMovimientos;

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  void _irA(int seccion) {
    FocusScope.of(context).unfocus();
    _paginas.animateToPage(
      seccion,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  void _verMovimientos(Cuenta cuenta) {
    setState(() => _cuentaMovimientos = cuenta.id);
    _irA(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // El contenido pasa POR DEBAJO de la barra: se ve a través del vidrio.
      resizeToAvoidBottomInset: true,
      body: FondoMiniBanco(
        child: PageView(
          controller: _paginas,
          children: [
            ResumenView(
              alVerCuenta: _verMovimientos,
              alTransferir: () => _irA(2),
            ),
            MovimientosSeccion(
              cuentaId: _cuentaMovimientos,
              alCambiarCuenta: (id) => setState(() => _cuentaMovimientos = id),
            ),
            TransferirSeccion(alCompletar: () => _irA(0)),
            const PerfilView(),
          ],
        ),
      ),
      bottomNavigationBar: BarraVidrio(
        controlador: _paginas,
        secciones: InicioView.secciones,
        alSeleccionar: _irA,
      ),
    );
  }
}

/// Título grande de cada sección.
class EncabezadoSeccion extends StatelessWidget {
  const EncabezadoSeccion({
    super.key,
    required this.titulo,
    this.subtitulo,
    this.accion,
  });

  final String titulo;
  final String? subtitulo;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (subtitulo != null)
                  Text(
                    subtitulo!,
                    style: texto.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                Text(
                  titulo,
                  style: texto.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          ?accion,
        ],
      ),
    );
  }
}
