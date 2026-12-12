import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../sesion/sesion_viewmodel.dart';

/// Pantalla principal provisional (Fase 5). En la Fase 6 se convierte en la lista de cuentas.
class InicioView extends StatelessWidget {
  const InicioView({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${sesion.nombreUsuario ?? ''}'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<SesionViewModel>().cerrarSesion(),
          ),
        ],
      ),
      body: const Center(child: Text('Sesión iniciada.')),
    );
  }
}
