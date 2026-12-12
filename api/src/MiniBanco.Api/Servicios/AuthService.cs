using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Data;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Models;
using MiniBanco.Api.Seguridad;

namespace MiniBanco.Api.Servicios;

public class AuthService(
    MiniBancoDbContext db,
    TokenService tokens,
    IPasswordHasher<Usuario> hasher,
    TimeProvider reloj,
    ILogger<AuthService> logger)
{
    // Hash de una contraseña cualquiera. Se verifica contra él cuando el email no existe,
    // para que "usuario inexistente" tarde lo mismo que "contraseña incorrecta"
    // y un atacante no pueda averiguar qué correos están registrados midiendo tiempos.
    private const string HashFicticio =
        "AQAAAAIAAYagAAAAEFMl4iMecUpa8CNHAU7UbqNL5hOGmLMqDvbw/x494H4CEAob9jtU1LINK+1cGPFNKw==";

    public async Task<TokensResponse?> LoginAsync(LoginRequest solicitud, CancellationToken ct)
    {
        var email = solicitud.Email.Trim().ToLowerInvariant();
        var usuario = await db.Usuarios.SingleOrDefaultAsync(u => u.Email == email, ct);

        if (usuario is null)
        {
            hasher.VerifyHashedPassword(null!, HashFicticio, solicitud.Password);
            return null;
        }

        var resultado = hasher.VerifyHashedPassword(usuario, usuario.PasswordHash, solicitud.Password);
        if (resultado == PasswordVerificationResult.Failed)
        {
            logger.LogWarning("Login fallido para el usuario {UsuarioId}", usuario.Id);
            return null;
        }

        if (resultado == PasswordVerificationResult.SuccessRehashNeeded)
        {
            // El algoritmo o las iteraciones cambiaron: actualizamos el hash aprovechando que tenemos la contraseña.
            usuario.PasswordHash = hasher.HashPassword(usuario, solicitud.Password);
        }

        return await EmitirAsync(usuario, familiaId: Guid.NewGuid(), ct);
    }

    /// <summary>
    /// Rotación: cada refresh token sirve UNA vez. Si llega uno ya rotado, alguien lo copió
    /// (el cliente legítimo ya tiene el nuevo), así que revocamos toda la familia.
    /// </summary>
    public async Task<TokensResponse?> RefrescarAsync(string refreshToken, CancellationToken ct)
    {
        var hash = TokenService.Hash(refreshToken);
        var actual = await db.RefreshTokens
            .Include(t => t.Usuario)
            .SingleOrDefaultAsync(t => t.TokenHash == hash, ct);

        if (actual?.Usuario is null) return null;

        var ahora = reloj.GetUtcNow().UtcDateTime;

        if (actual.RevocadoUtc is not null)
        {
            if (actual.Motivo == MotivoRevocacion.Rotado)
            {
                logger.LogWarning("Reuso de refresh token detectado. Familia {FamiliaId} revocada.", actual.FamiliaId);
                await RevocarFamiliaAsync(actual.FamiliaId, MotivoRevocacion.ReusoDetectado, ct);
            }
            return null;
        }

        if (actual.ExpiraUtc <= ahora) return null;

        actual.RevocadoUtc = ahora;
        actual.Motivo = MotivoRevocacion.Rotado;

        try
        {
            return await EmitirAsync(actual.Usuario, actual.FamiliaId, ct);
        }
        catch (DbUpdateConcurrencyException)
        {
            // Otra petición rotó este mismo token un instante antes (RevocadoUtc es token de concurrencia).
            return null;
        }
    }

    public async Task CerrarSesionAsync(string refreshToken, string? fidDispositivo, CancellationToken ct)
    {
        var hash = TokenService.Hash(refreshToken);
        var sesion = await db.RefreshTokens
            .Where(t => t.TokenHash == hash)
            .Select(t => new { t.FamiliaId, t.UsuarioId })
            .SingleOrDefaultAsync(ct);

        if (sesion is null) return; // Token desconocido: no sabemos de quién es, no tocamos nada.

        await RevocarFamiliaAsync(sesion.FamiliaId, MotivoRevocacion.Logout, ct);

        if (!string.IsNullOrWhiteSpace(fidDispositivo))
        {
            // Solo si el dispositivo es de ESE usuario: nadie puede dar de baja teléfonos ajenos.
            await db.Dispositivos
                .Where(d => d.Fid == fidDispositivo && d.UsuarioId == sesion.UsuarioId)
                .ExecuteDeleteAsync(ct);
        }
    }

    private async Task<TokensResponse> EmitirAsync(Usuario usuario, Guid familiaId, CancellationToken ct)
    {
        var (access, accessExpira) = tokens.CrearAccessToken(usuario);
        var (refresh, refreshHash, refreshExpira) = tokens.CrearRefreshToken();

        db.RefreshTokens.Add(new RefreshToken
        {
            UsuarioId = usuario.Id,
            TokenHash = refreshHash,
            FamiliaId = familiaId,
            CreadoUtc = reloj.GetUtcNow().UtcDateTime,
            ExpiraUtc = refreshExpira
        });
        await db.SaveChangesAsync(ct);

        return new TokensResponse(access, accessExpira, refresh, refreshExpira, usuario.NombreCompleto);
    }

    private Task RevocarFamiliaAsync(Guid familiaId, string motivo, CancellationToken ct)
    {
        var ahora = reloj.GetUtcNow().UtcDateTime;
        return db.RefreshTokens
            .Where(t => t.FamiliaId == familiaId && t.RevocadoUtc == null)
            .ExecuteUpdateAsync(s => s
                .SetProperty(t => t.RevocadoUtc, ahora)
                .SetProperty(t => t.Motivo, motivo), ct);
    }
}
