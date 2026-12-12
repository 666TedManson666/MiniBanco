using System.Security.Claims;
using Microsoft.IdentityModel.JsonWebTokens;

namespace MiniBanco.Api.Seguridad;

public static class ClaimsPrincipalExtensions
{
    /// <summary>El Id del usuario sale SIEMPRE del token firmado, nunca de la URL ni del body.</summary>
    public static int ObtenerUsuarioId(this ClaimsPrincipal usuario)
    {
        var sub = usuario.FindFirstValue(JwtRegisteredClaimNames.Sub)
            ?? throw new InvalidOperationException("El token no contiene 'sub'.");
        return int.Parse(sub);
    }
}
