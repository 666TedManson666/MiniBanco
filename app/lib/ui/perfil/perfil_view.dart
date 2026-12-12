import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/tema.dart';
import '../../config/app_config.dart';
import '../comun/vidrio.dart';
import '../inicio/inicio_view.dart';
import '../sesion/sesion_viewmodel.dart';

/// Sección "Perfil": datos del usuario, medidas de seguridad activas y cierre de sesión.
class PerfilView extends StatelessWidget {
  const PerfilView({super.key});

  @override
  Widget build(BuildContext context) {
    final nombre =
        context.select<SesionViewModel, String?>((s) => s.nombreUsuario) ?? '';
    final texto = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, InicioView.espacioBarra),
        children: [
          const EncabezadoSeccion(titulo: 'Perfil'),
          PanelVidrio(
            radio: 28,
            intensidad: 1.3,
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        ColoresMiniBanco.primario,
                        ColoresMiniBanco.violeta,
                      ],
                    ),
                  ),
                  child: const Icon(Icons.person_rounded, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombre,
                        style: texto.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Cliente MiniBanco',
                        style: texto.bodyMedium?.copyWith(
                          color: ColoresMiniBanco.textoSuave,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Seguridad',
            style: texto.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          const _FilaSeguridad(
            icono: Icons.timer_outlined,
            titulo: 'Cierre automático',
            detalle:
                'Tras ${AppConfig.minutosInactividad} minutos sin usar la app.',
          ),
          const _FilaSeguridad(
            icono: Icons.lock_outline_rounded,
            titulo: 'Sesión cifrada',
            detalle: 'Tus credenciales se guardan cifradas en este teléfono.',
          ),
          const _FilaSeguridad(
            icono: Icons.screenshot_monitor_outlined,
            titulo: 'Pantalla protegida',
            detalle: 'Las capturas de pantalla están bloqueadas.',
          ),
          const _FilaSeguridad(
            icono: Icons.https_outlined,
            titulo: 'Conexión segura',
            detalle: 'Toda la comunicación viaja por HTTPS.',
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            key: const Key('perfil_cerrar_sesion'),
            onPressed: () => context.read<SesionViewModel>().cerrarSesion(),
            style: OutlinedButton.styleFrom(
              foregroundColor: ColoresMiniBanco.peligro,
              side: BorderSide(
                color: ColoresMiniBanco.peligro.withValues(alpha: 0.6),
              ),
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}

class _FilaSeguridad extends StatelessWidget {
  const _FilaSeguridad({
    required this.icono,
    required this.titulo,
    required this.detalle,
  });

  final IconData icono;
  final String titulo;
  final String detalle;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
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
          Icon(icono, color: ColoresMiniBanco.acento),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: texto.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  detalle,
                  style: texto.bodySmall?.copyWith(
                    color: ColoresMiniBanco.textoSuave,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
