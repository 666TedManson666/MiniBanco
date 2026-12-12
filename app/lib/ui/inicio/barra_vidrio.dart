import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/tema.dart';
import '../comun/vidrio.dart';

class SeccionBarra {
  const SeccionBarra({
    required this.icono,
    required this.iconoActivo,
    required this.etiqueta,
  });

  final IconData icono;
  final IconData iconoActivo;
  final String etiqueta;
}

/// Barra de navegación flotante de "vidrio líquido".
///
/// Escucha al [PageController] en cada fotograma, así que la burbuja de selección
/// acompaña al dedo mientras deslizas entre secciones (no salta al final).
/// Mientras viaja de una sección a otra se ESTIRA y luego recupera su forma,
/// como una gota: de ahí el efecto "líquido".
class BarraVidrio extends StatelessWidget {
  const BarraVidrio({
    super.key,
    required this.controlador,
    required this.secciones,
    required this.alSeleccionar,
  });

  final PageController controlador;
  final List<SeccionBarra> secciones;
  final ValueChanged<int> alSeleccionar;

  static const alto = 72.0;

  @override
  Widget build(BuildContext context) {
    final abajo = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 12 + abajo),
      child: PanelVidrio(
        radio: 36,
        desenfoque: 26,
        intensidad: 1.2,
        child: SizedBox(
          height: alto,
          child: LayoutBuilder(
            builder: (context, restricciones) {
              final ancho = restricciones.maxWidth / secciones.length;
              return AnimatedBuilder(
                animation: controlador,
                builder: (context, _) {
                  final pagina = _paginaActual();
                  return Stack(
                    children: [
                      _Burbuja(pagina: pagina, anchoSeccion: ancho),
                      Row(
                        children: [
                          for (var i = 0; i < secciones.length; i++)
                            Expanded(
                              child: _Boton(
                                key: Key('nav_$i'),
                                seccion: secciones[i],
                                // 1 = totalmente seleccionada, 0 = lejos.
                                cercania: (1 - (pagina - i).abs()).clamp(
                                  0.0,
                                  1.0,
                                ),
                                alTocar: () => alSeleccionar(i),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  double _paginaActual() {
    if (controlador.hasClients && controlador.position.haveDimensions) {
      return controlador.page ?? controlador.initialPage.toDouble();
    }
    return controlador.initialPage.toDouble();
  }
}

class _Burbuja extends StatelessWidget {
  const _Burbuja({required this.pagina, required this.anchoSeccion});

  final double pagina;
  final double anchoSeccion;

  @override
  Widget build(BuildContext context) {
    // En la mitad del trayecto (fracción 0.5) la burbuja está más estirada.
    final fraccion = pagina - pagina.floorToDouble();
    final estiramiento = math.sin(fraccion * math.pi) * anchoSeccion * 0.45;
    const margen = 6.0;

    return Positioned(
      left: pagina * anchoSeccion + margen - estiramiento / 2,
      top: 8,
      bottom: 8,
      width: anchoSeccion - margen * 2 + estiramiento,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            colors: [
              ColoresMiniBanco.primario.withValues(alpha: 0.55),
              ColoresMiniBanco.acento.withValues(alpha: 0.35),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.30)),
          boxShadow: [
            BoxShadow(
              color: ColoresMiniBanco.primario.withValues(alpha: 0.45),
              blurRadius: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _Boton extends StatelessWidget {
  const _Boton({
    super.key,
    required this.seccion,
    required this.cercania,
    required this.alTocar,
  });

  final SeccionBarra seccion;
  final double cercania;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final seleccionada = cercania > 0.5;
    final color = Color.lerp(
      ColoresMiniBanco.textoSuave,
      Colors.white,
      cercania,
    )!;

    return Semantics(
      button: true,
      selected: seleccionada,
      label: seccion.etiqueta,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alTocar,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.scale(
              scale: 1 + 0.12 * cercania,
              child: Icon(
                seleccionada ? seccion.iconoActivo : seccion.icono,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              seccion.etiqueta,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: seleccionada ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
