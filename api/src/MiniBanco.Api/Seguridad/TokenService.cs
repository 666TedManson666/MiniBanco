using System.Security.Cryptography;
using System.Text;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;
using MiniBanco.Api.Models;

namespace MiniBanco.Api.Seguridad;

public class TokenService(IOptions<JwtOpciones> opciones, TimeProvider reloj)
{
    private readonly JwtOpciones _jwt = opciones.Value;

    public static SymmetricSecurityKey CrearClave(JwtOpciones jwt) =>
        new(Encoding.UTF8.GetBytes(jwt.ClaveFirma));

    /// <summary>Access token JWT firmado con HMAC-SHA256. Corto: si se filtra, caduca pronto.</summary>
    public (string Token, DateTime ExpiraUtc) CrearAccessToken(Usuario usuario)
    {
        var ahora = reloj.GetUtcNow().UtcDateTime;
        var expira = ahora.AddMinutes(_jwt.MinutosAccessToken);

        var descriptor = new SecurityTokenDescriptor
        {
            Issuer = _jwt.Emisor,
            Audience = _jwt.Audiencia,
            IssuedAt = ahora,
            NotBefore = ahora,
            Expires = expira,
            Claims = new Dictionary<string, object>
            {
                [JwtRegisteredClaimNames.Sub] = usuario.Id.ToString(),
                [JwtRegisteredClaimNames.Email] = usuario.Email,
                [JwtRegisteredClaimNames.Name] = usuario.NombreCompleto,
                [JwtRegisteredClaimNames.Jti] = Guid.NewGuid().ToString()
            },
            SigningCredentials = new SigningCredentials(CrearClave(_jwt), SecurityAlgorithms.HmacSha256)
        };

        return (new JsonWebTokenHandler().CreateToken(descriptor), expira);
    }

    /// <summary>
    /// Refresh token: 64 bytes aleatorios criptográficos (no es un JWT; es opaco).
    /// Devuelve el valor para el cliente y el hash que guardamos en la base de datos.
    /// </summary>
    public (string Token, string Hash, DateTime ExpiraUtc) CrearRefreshToken()
    {
        var token = Base64UrlEncoder.Encode(RandomNumberGenerator.GetBytes(64));
        var expira = reloj.GetUtcNow().UtcDateTime.AddDays(_jwt.DiasRefreshToken);
        return (token, Hash(token), expira);
    }

    public static string Hash(string token) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token)));
}
