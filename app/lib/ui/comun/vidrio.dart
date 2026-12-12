import 'dart:ui';

import 'package:flutter/material.dart';

import '../../app/tema.dart';

/// Fondo azul oscuro con "luces" difusas de color. El vidrio necesita algo detrás
/// que desenfocar: sobre un color plano, el efecto no se notaría.
class FondoMiniBanco extends StatelessWidget {
  const FondoMiniBanco({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ColoresMiniBanco.fondo, ColoresMiniBanco.fondoProfundo],
        ),
      ),
      child: Stack(
        children: [
          const _Luz(
            alineacion: Alignment(-1.3, -0.9),
            color: ColoresMiniBanco.primario,
            tamano: 340,
          ),
          const _Luz(
            alineacion: Alignment(1.4, -0.1),
            color: ColoresMiniBanco.violeta,
            tamano: 300,
          ),
          const _Luz(
            alineacion: Alignment(-0.6, 1.2),
            color: ColoresMiniBanco.acento,
            tamano: 280,
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Luz extends StatelessWidget {
  const _Luz({
    required this.alineacion,
    required this.color,
    required this.tamano,
  });

  final Alignment alineacion;
  final Color color;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alineacion,
      child: IgnorePointer(
        child: Container(
          width: tamano,
          height: tamano,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: 0.35),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Panel de "vidrio líquido": desenfoca lo que hay detrás (BackdropFilter), lo tiñe
/// con un degradado translúcido y le pone un borde con brillo, como el borde de un cristal.
class PanelVidrio extends StatelessWidget {
  const PanelVidrio({
    super.key,
    required this.child,
    this.radio = 24,
    this.desenfoque = 22,
    this.padding = EdgeInsets.zero,
    this.intensidad = 1,
  });

  final Widget child;
  final double radio;
  final double desenfoque;
  final EdgeInsetsGeometry padding;

  /// 1 = vidrio normal; valores mayores lo hacen más opaco (más luz reflejada).
  final double intensidad;

  @override
  Widget build(BuildContext context) {
    final borde = BorderRadius.circular(radio);
    return ClipRRect(
      borderRadius: borde,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: desenfoque, sigmaY: desenfoque),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borde,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.16 * intensidad),
                Colors.white.withValues(alpha: 0.04 * intensidad),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
