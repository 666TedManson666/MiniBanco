import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../core/api/api_client.dart';
import '../core/storage/token_storage.dart';
import '../data/remote/minibanco_api.dart';
import '../data/repositories/auth_repository.dart';
import '../ui/sesion/sesion_viewmodel.dart';

/// "Composition root": el único lugar donde se crean y conectan las piezas.
/// Es lo mismo que registrar servicios en Program.cs de ASP.NET Core,
/// pero a mano (en Flutter no hay contenedor de DI incorporado).
class Dependencias {
  Dependencias._({
    required this.tokens,
    required this.cliente,
    required this.api,
    required this.auth,
    required this.sesion,
  });

  factory Dependencias.crear() {
    final tokens = TokenStorage();
    final cliente = ApiClient(tokens: tokens);
    final api = MiniBancoApi(cliente);
    final auth = AuthRepository(api: api, tokens: tokens);
    final sesion = SesionViewModel(auth: auth);

    // Si el interceptor no puede renovar el token, la sesión se cierra.
    cliente.alExpirarSesion = sesion.sesionExpirada;

    return Dependencias._(
      tokens: tokens,
      cliente: cliente,
      api: api,
      auth: auth,
      sesion: sesion,
    );
  }

  final TokenStorage tokens;
  final ApiClient cliente;
  final MiniBancoApi api;
  final AuthRepository auth;
  final SesionViewModel sesion;

  /// Lo que las pantallas pueden pedir con `context.read<T>()`.
  List<SingleChildWidget> get providers => [
    Provider<AuthRepository>.value(value: auth),
    ChangeNotifierProvider<SesionViewModel>.value(value: sesion),
  ];
}
