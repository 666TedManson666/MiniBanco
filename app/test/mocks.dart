import 'package:minibanco/data/repositories/auth_repository.dart';
import 'package:minibanco/ui/sesion/sesion_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

// mocktail crea dobles de prueba sin generar código (como Moq en .NET).
class MockAuthRepository extends Mock implements AuthRepository {}

class MockSesionViewModel extends Mock implements SesionViewModel {}
