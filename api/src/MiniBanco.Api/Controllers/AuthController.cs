using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Seguridad;
using MiniBanco.Api.Servicios;

namespace MiniBanco.Api.Controllers;

[ApiController]
[Route("api/auth")]
[AllowAnonymous] // Excepción explícita a la política global "todo requiere autenticación".
public class AuthController(AuthService auth) : ControllerBase
{
    [HttpPost("login")]
    [EnableRateLimiting(PoliticasLimite.Login)]
    public async Task<ActionResult<TokensResponse>> Login(LoginRequest solicitud, CancellationToken ct)
    {
        var tokens = await auth.LoginAsync(solicitud, ct);
        // Mismo mensaje para "no existe" y "contraseña mala": no revelamos qué correos están registrados.
        return tokens is null
            ? Problem(statusCode: StatusCodes.Status401Unauthorized, title: "Credenciales inválidas.")
            : Ok(tokens);
    }

    [HttpPost("refresh")]
    [EnableRateLimiting(PoliticasLimite.Login)]
    public async Task<ActionResult<TokensResponse>> Refresh(RefreshRequest solicitud, CancellationToken ct)
    {
        var tokens = await auth.RefrescarAsync(solicitud.RefreshToken, ct);
        return tokens is null
            ? Problem(statusCode: StatusCodes.Status401Unauthorized, title: "Sesión expirada.")
            : Ok(tokens);
    }

    /// <summary>Siempre 204: no confirmamos si el token existía.</summary>
    [HttpPost("logout")]
    public async Task<IActionResult> Logout(LogoutRequest solicitud, CancellationToken ct)
    {
        await auth.CerrarSesionAsync(solicitud.RefreshToken, solicitud.FidDispositivo, ct);
        return NoContent();
    }
}
