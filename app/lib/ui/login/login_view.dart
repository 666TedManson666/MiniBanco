import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/tema.dart';
import '../comun/vidrio.dart';
import 'login_viewmodel.dart';

/// Vista del login: solo dibuja el estado del ViewModel y le reenvía las acciones.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  /// Crea la vista junto con SU ViewModel (vive y muere con la pantalla).
  static Widget conViewModel() => ChangeNotifierProvider(
    create: (context) =>
        LoginViewModel(auth: context.read(), sesion: context.read()),
    child: const LoginView(),
  );

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  // Los TextEditingController son estado de la VISTA (cursor, selección...), no del ViewModel.
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _ocultarPassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _ingresar() {
    FocusScope.of(context).unfocus();
    context.read<LoginViewModel>().iniciarSesion(_email.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LoginViewModel>();
    final tema = Theme.of(context);

    return Scaffold(
      body: FondoMiniBanco(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                ColoresMiniBanco.primario,
                                ColoresMiniBanco.violeta,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: ColoresMiniBanco.primario.withValues(
                                  alpha: 0.5,
                                ),
                                blurRadius: 28,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.account_balance_rounded,
                            size: 40,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'MiniBanco',
                        textAlign: TextAlign.center,
                        style: tema.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Tu banca, segura y simple',
                        textAlign: TextAlign.center,
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: ColoresMiniBanco.textoSuave,
                        ),
                      ),
                      const SizedBox(height: 32),
                      PanelVidrio(
                        radio: 28,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              key: const Key('login_email'),
                              controller: _email,
                              enabled: !vm.cargando,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              autocorrect: false,
                              decoration: const InputDecoration(
                                labelText: 'Correo electrónico',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              key: const Key('login_password'),
                              controller: _password,
                              enabled: !vm.cargando,
                              obscureText: _ocultarPassword,
                              enableSuggestions: false,
                              autocorrect: false,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) => _ingresar(),
                              decoration: InputDecoration(
                                labelText: 'Contraseña',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _ocultarPassword
                                      ? 'Mostrar contraseña'
                                      : 'Ocultar contraseña',
                                  icon: Icon(
                                    _ocultarPassword
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                  onPressed: () => setState(
                                    () => _ocultarPassword = !_ocultarPassword,
                                  ),
                                ),
                              ),
                            ),
                            if (vm.error != null) ...[
                              const SizedBox(height: 16),
                              Text(
                                vm.error!,
                                key: const Key('login_error'),
                                style: TextStyle(color: tema.colorScheme.error),
                              ),
                            ],
                            const SizedBox(height: 24),
                            FilledButton(
                              key: const Key('login_boton'),
                              onPressed: vm.cargando ? null : _ingresar,
                              child: vm.cargando
                                  ? const SizedBox.square(
                                      dimension: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Ingresar'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
