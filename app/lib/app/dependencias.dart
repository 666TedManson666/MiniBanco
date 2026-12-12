import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../core/api/api_client.dart';
import '../core/storage/token_storage.dart';
import '../data/remote/minibanco_api.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/cuentas_repository.dart';
import '../data/repositories/movimientos_repository.dart';
import '../data/repositories/transferencias_repository.dart';
import '../ui/sesion/sesion_viewmodel.dart';

/// "Composition root": el único lugar donde se crean y conectan las piezas.
/// Es lo mismo que registrar servicios en Program.cs de ASP.NET Core,
/// pero a mano (en Flutter no hay contenedor de DI incorporado).
class Dependencias {
  Dependencias._({
    required this.api,
    required this.auth,
    required this.cuentas,
    required this.movimientos,
    required this.transferencias,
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
      api: api,
      auth: auth,
      cuentas: CuentasRepository(api: api),
      movimientos: MovimientosRepository(api: api),
      transferencias: TransferenciasRepository(api: api),
      sesion: sesion,
    );
  }

  final MiniBancoApi api;
  final AuthRepository auth;
  final CuentasRepository cuentas;
  final MovimientosRepository movimientos;
  final TransferenciasRepository transferencias;
  final SesionViewModel sesion;

  /// Lo que las pantallas pueden pedir con `context.read<T>()`.
  List<SingleChildWidget> get providers => [
    Provider<AuthRepository>.value(value: auth),
    Provider<CuentasRepository>.value(value: cuentas),
    Provider<MovimientosRepository>.value(value: movimientos),
    Provider<TransferenciasRepository>.value(value: transferencias),
    ChangeNotifierProvider<SesionViewModel>.value(value: sesion),
  ];
}
