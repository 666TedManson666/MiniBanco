using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;
using MiniBanco.Api.Data;
using MiniBanco.Api.Models;
using MiniBanco.Api.Notificaciones;
using MiniBanco.Api.Seguridad;
using MiniBanco.Api.Servicios;

var builder = WebApplication.CreateBuilder(args);

// ---------- Datos ----------
var connectionString = builder.Configuration.GetConnectionString("MiniBanco")
    ?? throw new InvalidOperationException("Falta la cadena de conexión 'MiniBanco'.");

builder.Services.AddDbContext<MiniBancoDbContext>(options =>
    options.UseSqlServer(connectionString));

// ---------- Seguridad: JWT ----------
builder.Services.AddOptions<JwtOpciones>()
    .Bind(builder.Configuration.GetSection(JwtOpciones.Seccion))
    .ValidateDataAnnotations()
    .ValidateOnStart(); // Falla al arrancar si falta la clave, no en el primer login.

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer();

// Configuramos JwtBearer a partir de JwtOpciones ya validadas (y sobrescribibles en las pruebas).
builder.Services.AddOptions<JwtBearerOptions>(JwtBearerDefaults.AuthenticationScheme)
    .Configure<IOptions<JwtOpciones>>((o, jwt) =>
    {
        o.MapInboundClaims = false; // Conserva "sub", "email"... sin renombrarlos a URIs de Microsoft.
        o.TokenValidationParameters = new TokenValidationParameters
        {
            ValidIssuer = jwt.Value.Emisor,
            ValidAudience = jwt.Value.Audiencia,
            IssuerSigningKey = TokenService.CrearClave(jwt.Value),
            ValidAlgorithms = [SecurityAlgorithms.HmacSha256], // Rechaza "alg: none" y otros.
            ValidateIssuer = true,
            ValidateAudience = true,
            ValidateIssuerSigningKey = true,
            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromSeconds(30), // Por defecto son 5 min: un token de 15 duraría 20.
            NameClaimType = JwtRegisteredClaimNames.Name
        };
    });

// Seguro por defecto: TODO endpoint exige usuario autenticado salvo que diga [AllowAnonymous].
builder.Services.AddAuthorizationBuilder()
    .SetFallbackPolicy(new AuthorizationPolicyBuilder().RequireAuthenticatedUser().Build());

// Límite de intentos de login por IP (fuerza bruta).
var intentosLogin = builder.Configuration.GetValue("Seguridad:LoginIntentosPorMinuto", 5);
builder.Services.AddRateLimiter(o =>
{
    o.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    // Respuesta en el mismo formato que el resto de errores (ProblemDetails) y con Retry-After,
    // para que el cliente sepa cuánto esperar.
    o.OnRejected = async (contexto, ct) =>
    {
        var http = contexto.HttpContext;
        http.Response.Headers.RetryAfter = "60";
        await http.RequestServices.GetRequiredService<IProblemDetailsService>().WriteAsync(new ProblemDetailsContext
        {
            HttpContext = http,
            ProblemDetails = { Status = StatusCodes.Status429TooManyRequests, Title = "Demasiados intentos. Espera un minuto." }
        });
    };
    o.AddPolicy(PoliticasLimite.Login, http => RateLimitPartition.GetFixedWindowLimiter(
        http.Connection.RemoteIpAddress?.ToString() ?? "desconocida",
        _ => new FixedWindowRateLimiterOptions
        {
            PermitLimit = intentosLogin,
            Window = TimeSpan.FromMinutes(1),
            QueueLimit = 0
        }));
});

// ---------- Servicios de la aplicación ----------
builder.Services.AddSingleton(TimeProvider.System);
builder.Services.AddSingleton<IPasswordHasher<Usuario>, PasswordHasher<Usuario>>();
builder.Services.AddScoped<TokenService>();
builder.Services.AddScoped<AuthService>();
builder.Services.AddScoped<TransferenciaService>();

// --- Notificaciones push ---
// Con la ruta al JSON de la cuenta de servicio (user-secrets) se envía por Firebase;
// sin ella, los avisos solo se registran en el log y la API funciona igual.
builder.Services.AddSingleton<ColaNotificaciones>();
builder.Services.AddHostedService<ServicioEnvioNotificaciones>();
builder.Services.AddSingleton<INotificadorPush>(sp =>
{
    var ruta = builder.Configuration["Firebase:RutaCredenciales"];
    return string.IsNullOrWhiteSpace(ruta)
        ? ActivatorUtilities.CreateInstance<NotificadorSoloRegistro>(sp)
        : FcmNotificador.Crear(ruta, sp.GetRequiredService<ILogger<FcmNotificador>>());
});

builder.Services.AddControllers();
builder.Services.AddProblemDetails(); // Errores en formato estándar RFC 9457, sin stack traces.
builder.Services.AddOpenApi();

var app = builder.Build();

app.UseExceptionHandler();
app.UseStatusCodePages();

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi().AllowAnonymous();
}
else
{
    // HSTS: el navegador/cliente recordará usar solo HTTPS con este dominio.
    // No en desarrollo: "localhost" quedaría marcado y afectaría a otros proyectos.
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();
app.MapControllers();

app.Run();

// Expone Program a WebApplicationFactory en las pruebas de integración.
public partial class Program;
