# MiniBanco

App de práctica de banca digital: **API en ASP.NET Core** + **app móvil en Flutter** (Android).
Login con JWT, cuentas, movimientos, transferencias con confirmación e idempotencia, modo sin
conexión con SQLite, cierre de sesión por inactividad y notificaciones push con Firebase.

> Proyecto de aprendizaje. Los datos son ficticios y el dinero es simulado.

[![CI](https://github.com/666TedManson666/MiniBanco/actions/workflows/ci.yml/badge.svg)](https://github.com/666TedManson666/MiniBanco/actions/workflows/ci.yml)

---

## Contenido

- [Arquitectura](#arquitectura)
- [Requisitos](#requisitos)
- [Puesta en marcha](#puesta-en-marcha)
- [Notificaciones push (Firebase)](#notificaciones-push-firebase)
- [Endpoints de la API](#endpoints-de-la-api)
- [Seguridad](#seguridad)
- [Pruebas y CI](#pruebas-y-ci)
- [Decisiones y desviaciones del enunciado](#decisiones-y-desviaciones-del-enunciado)
- [Limitaciones conocidas](#limitaciones-conocidas)

---

## Arquitectura

```
MiniBanco/
├── api/                          ASP.NET Core Web API (.NET 10)
│   ├── src/MiniBanco.Api/
│   │   ├── Controllers/          Auth, Cuentas, Transferencias, Dispositivos
│   │   ├── Servicios/            AuthService, TransferenciaService (reglas de negocio)
│   │   ├── Seguridad/            JWT, refresh tokens, límites de intentos
│   │   ├── Notificaciones/       Cola + BackgroundService + Firebase (o log)
│   │   ├── Data/                 DbContext, semilla y migraciones de EF Core
│   │   └── Models/ Dtos/
│   └── tests/MiniBanco.Api.Tests/  Pruebas de integración contra SQL Server real
├── app/                          Flutter (MVVM + repositorios, Provider)
│   ├── lib/
│   │   ├── app/                  Composition root (dependencias) y raíz de la app
│   │   ├── config/               Configuración por --dart-define
│   │   ├── core/                 API (Dio + interceptor), almacenamiento seguro, push, dinero
│   │   ├── data/                 Modelos, fuente remota, SQLite local y repositorios
│   │   └── ui/                   Vistas + ViewModels (login, cuentas, movimientos, transferencia)
│   └── test/                     Pruebas de ViewModels, repositorios, SQLite y widget del login
├── scripts/ejecutar-app.ps1      Lanza la app apuntando a la API local por HTTPS
└── .github/workflows/ci.yml      Compila y prueba API y app en cada PR
```

### App: MVVM con repositorios

```
Vista (Widget)  ──escucha──▶  ViewModel (ChangeNotifier)  ──usa──▶  Repositorio  ──▶  API (Dio)
                                                                       │
                                                                       └──▶  SQLite (caché) / almacenamiento seguro
```

- **Vista**: solo pinta el estado y reenvía acciones. No sabe de HTTP ni de SQLite.
- **ViewModel**: estado de la pantalla y validaciones. Se prueba sin Flutter.
- **Repositorio**: decide de dónde salen los datos (p. ej. API primero, caché si no hay red).
- **Composition root** (`lib/app/dependencias.dart`): el único lugar donde se crean las piezas,
  como `Program.cs` en ASP.NET Core.

Si vienes de .NET: `ChangeNotifier` ≈ `INotifyPropertyChanged`, `Provider` ≈ inyección de
dependencias por el árbol de widgets, `Future` ≈ `Task`, `Stream` ≈ `IObservable`.

## Requisitos

| Herramienta | Versión usada |
|---|---|
| .NET SDK | 10.0.405 (fijado en `api/global.json`) |
| SQL Server | 2025 Express (local) · contenedor `mssql/server:2025-latest` en CI |
| Flutter / Dart | 3.47.1 / 3.13 |
| Android | SDK 36, emulador o teléfono con Android 7+ (minSdk 24) |
| GitHub CLI | opcional, para PRs |

## Puesta en marcha

### 1. API

```powershell
cd api/src/MiniBanco.Api

# Clave de firma de los JWT: NUNCA en el repositorio (user-secrets vive en tu perfil de Windows).
$bytes = New-Object byte[] 48; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
dotnet user-secrets set "Jwt:ClaveFirma" ([Convert]::ToBase64String($bytes))

# Base de datos (usa .\SQLEXPRESS con autenticación de Windows; ver appsettings.Development.json)
dotnet tool install --global dotnet-ef
dotnet ef database update

dotnet dev-certs https --trust
dotnet run --launch-profile https      # https://localhost:7237
```

Usuarios de prueba (contraseña `MiniBanco#2026`):

| Usuario | Cuentas |
|---|---|
| ana@minibanco.test | 0401000001 (Ahorro, 1,250.00) · 0402000002 (Corriente, 300.50) |
| luis@minibanco.test | 0401000003 (Ahorro, 980.00) |

`MiniBanco.Api.http` tiene todas las peticiones listas para Visual Studio / VS Code.

### 2. App

Con la API corriendo y un emulador abierto:

```powershell
./scripts/ejecutar-app.ps1
```

El script calcula la huella SHA-256 del certificado de desarrollo de .NET y la pasa a la app
(`--dart-define=DEV_CERT_SHA256=...`) para que el emulador confíe **solo** en ese certificado y
**solo en modo debug**. La URL por defecto es `https://10.0.2.2:7237` (el "localhost" de tu PC
visto desde el emulador). Opciones: `-ApiBaseUrl`, `-Dispositivo`.

Configuración por `--dart-define`:

| Clave | Para qué | Por defecto |
|---|---|---|
| `API_BASE_URL` | URL de la API (debe ser `https://`) | `https://10.0.2.2:7237` (obligatoria en release) |
| `DEV_CERT_SHA256` | Huella del certificado de desarrollo (solo debug) | vacía |
| `MINUTOS_INACTIVIDAD` | Cierre de sesión por inactividad | 5 |

## Notificaciones push (Firebase)

Todo funciona **sin** Firebase: la API escribe el aviso en el log y la app no pide permisos.
Para activarlas de verdad:

1. En la [consola de Firebase](https://console.firebase.google.com) crea un proyecto y añade
   una app Android con el paquete `dev.minibanco.minibanco`.
2. Descarga `google-services.json` y colócalo en `app/android/app/`. Gradle aplica el plugin
   de Google Services solo si el archivo existe. **Está en `.gitignore`: no lo subas.**
3. En *Configuración del proyecto → Cuentas de servicio*, genera una clave privada (JSON).
   Guárdala **fuera del repositorio** y configura su ruta en la API:
   ```powershell
   cd api/src/MiniBanco.Api
   dotnet user-secrets set "Firebase:RutaCredenciales" "C:\ruta\segura\minibanco-firebase-adminsdk.json"
   ```
4. Reinicia la API y la app. Al iniciar sesión la app pide permiso de notificaciones (Android 13+),
   registra el teléfono (`PUT /api/dispositivos`) y, al transferir, emisor y receptor reciben un aviso.

Se usa la API actual de FCM basada en **FID** (Firebase Installation ID: `register()` /
`onRegistered` en la app y `MulticastMessage.Fids` en el servidor). Los antiguos *registration
tokens* (`getToken`, `Tokens`) están obsoletos en firebase_messaging 17 y FirebaseAdmin 3.7.

## Endpoints de la API

Todos requieren `Authorization: Bearer <access token>` salvo los de `/api/auth`.

| Método | Ruta | Descripción |
|---|---|---|
| POST | `/api/auth/login` | Devuelve access token (15 min) y refresh token (7 días). Máx. 5 intentos/min por IP |
| POST | `/api/auth/refresh` | Rota el refresh token. Reusar uno viejo revoca toda la sesión |
| POST | `/api/auth/logout` | Revoca la sesión y (opcional) da de baja el teléfono para push |
| GET | `/api/cuentas` | Cuentas del usuario del token |
| GET | `/api/cuentas/{id}/movimientos?pagina=1&tamano=50` | Movimientos paginados (máx. 100) |
| POST | `/api/transferencias` | Requiere header `Idempotency-Key`. 201 o respuesta repetida con `Idempotent-Replayed: true` |
| PUT | `/api/dispositivos` | Registra el FID del teléfono para notificaciones |

Los errores siguen **ProblemDetails** (RFC 9457): `{ "status": 422, "title": "Fondos insuficientes." }`.

## Seguridad

**API**
- Contraseñas con `PasswordHasher` (PBKDF2) y tiempo de respuesta igualado entre "no existe" y
  "contraseña incorrecta".
- JWT HS256 de vida corta. Refresh tokens opacos guardados como hash SHA-256, con rotación y
  **detección de reutilización** (si alguien usa uno ya rotado, se revoca toda la familia).
- Política global "todo requiere autenticación"; las cuentas de otro usuario responden 404 (no 403)
  para no revelar que existen (prevención de BOLA/IDOR).
- Transferencias atómicas: débito con `UPDATE ... WHERE Saldo >= @monto`, una sola transacción con
  la respuesta idempotente e índice único para resolver carreras con la misma clave.
- Límite de intentos en login/refresh (429 con `Retry-After`), HSTS fuera de desarrollo.
- Secretos (clave JWT, credenciales de Firebase) solo en user-secrets o variables de entorno.

**App**
- Tokens en `flutter_secure_storage` (cifrados con una clave del Android Keystore).
- Solo HTTPS (`validar()` rechaza `http://`; `cleartextTrafficPermitted=false` para código nativo).
  El certificado de desarrollo se acepta solo en debug y solo si coincide su huella.
- Cierre de sesión por inactividad: con la app abierta, en segundo plano y entre aperturas.
- `FLAG_SECURE`: sin capturas de pantalla y contenido oculto en "recientes".
- Sin copias de seguridad (`allowBackup=false` + `dataExtractionRules`).
- La caché de SQLite y el registro push se borran al cerrar sesión.
- Firma de release desde `android/key.properties` (ignorado por Git).

## Pruebas y CI

```powershell
cd api;  dotnet test            # 34 pruebas de integración (SQL Server real)
cd app;  flutter test           # 51 pruebas
```

| Qué | Dónde |
|---|---|
| ViewModels: login, sesión/inactividad (`fake_async`), cuentas, movimientos, transferencia (clave de idempotencia) | `app/test/ui/` |
| Repositorios: auth, movimientos (red + caché) | `app/test/data/` |
| SQLite real en memoria (`sqflite_common_ffi`) | `app/test/data/movimientos_local_data_source_test.dart` |
| Widget del login | `app/test/ui/login/login_view_test.dart` |
| API completa en memoria contra SQL Server: auth, BOLA, concurrencia de transferencias, idempotencia, límite de intentos, notificaciones | `api/tests/` |

Cada base de datos de prueba se crea y se borra por clase. En CI se usa un contenedor de
SQL Server con contraseña generada por ejecución.

**GitHub Actions** (`.github/workflows/ci.yml`) corre en cada PR:
- **API (.NET)**: compilación con advertencias como errores, revisión de paquetes vulnerables y pruebas.
- **App (Flutter)**: formato, análisis estático, pruebas con cobertura y compilación del APK.

**Flujo de trabajo**: una rama por funcionalidad (`feature/...`), PR a `main`, CI en verde
(obligatorio por protección de rama) y *squash merge* con mensaje convencional (`feat(api): ...`).

## Decisiones y desviaciones del enunciado

| Enunciado | Decisión | Motivo |
|---|---|---|
| .NET 8 | **.NET 10** | .NET 8 sale de soporte el 10/11/2026; .NET 10 es la LTS vigente |
| Riverpod o Provider | **Provider** | Más cercano a la DI de .NET; menos conceptos nuevos a la vez |
| Notificación al completar transferencia | Emisor **y** receptor, enviadas en segundo plano | La transferencia no debe depender de que Firebase responda |
| FCM con tokens | **FID** | Los registration tokens están obsoletos en los SDK actuales |
| — | Dinero como `decimal(18,2)` en la API y **centavos enteros** en la app | `double` no representa bien 0.10 |
| — | Pruebas de API contra SQL Server real | Transacciones, bloqueos e índices únicos no se pueden probar con un proveedor en memoria |

## Limitaciones conocidas

- **Caché sin cifrar**: los movimientos en SQLite no están cifrados (los tokens sí). Lo mitigan el
  sandbox de Android, no tener backups y el borrado al cerrar sesión. En producción: SQLCipher.
- **Cola de notificaciones en memoria**: si la API se reinicia justo tras una transferencia, ese
  aviso se pierde (el dinero no). En producción: patrón *Outbox*.
- Solo Android (no se generaron iOS ni web).
- Sin *certificate pinning* en release: se confía en las CA del sistema.
- `flutter doctor` puede mostrar "Android license status unknown" aunque las licencias estén
  aceptadas; la compilación funciona.
