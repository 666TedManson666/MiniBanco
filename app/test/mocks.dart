import 'package:minibanco/core/storage/token_storage.dart';
import 'package:minibanco/data/local/movimientos_local_data_source.dart';
import 'package:minibanco/data/models/cuenta.dart';
import 'package:minibanco/data/models/transferencia.dart';
import 'package:minibanco/data/remote/minibanco_api.dart';
import 'package:minibanco/data/repositories/auth_repository.dart';
import 'package:minibanco/data/repositories/cuentas_repository.dart';
import 'package:minibanco/data/repositories/movimientos_repository.dart';
import 'package:minibanco/data/repositories/transferencias_repository.dart';
import 'package:minibanco/ui/sesion/sesion_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

// mocktail crea dobles de prueba sin generar código (como Moq en .NET).
class MockAuthRepository extends Mock implements AuthRepository {}

class MockSesionViewModel extends Mock implements SesionViewModel {}

class MockCuentasRepository extends Mock implements CuentasRepository {}

class MockTransferenciasRepository extends Mock
    implements TransferenciasRepository {}

/// mocktail necesita un valor "de relleno" para usar any() con tipos propios.
void registrarValoresDeRelleno() {
  registerFallbackValue(
    const SolicitudTransferencia(
      cuentaOrigenId: 0,
      numeroCuentaDestino: '',
      montoCentavos: 0,
    ),
  );
}

const cuentaAhorro = Cuenta(
  id: 1,
  numero: '0401000001',
  tipo: 'Ahorro',
  moneda: 'USD',
  saldoCentavos: 125000,
);

const cuentaCorriente = Cuenta(
  id: 2,
  numero: '0402000002',
  tipo: 'Corriente',
  moneda: 'USD',
  saldoCentavos: 30050,
);

class MockMiniBancoApi extends Mock implements MiniBancoApi {}

class MockMovimientosLocalDataSource extends Mock
    implements MovimientosLocalDataSource {}

class MockTokenStorage extends Mock implements TokenStorage {}

class MockMovimientosRepository extends Mock implements MovimientosRepository {}
