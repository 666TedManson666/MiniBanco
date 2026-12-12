using System.ComponentModel.DataAnnotations;

namespace MiniBanco.Api.Seguridad;

/// <summary>Sección "Jwt" de la configuración. Se valida al arrancar: si falta algo, la API no inicia.</summary>
public class JwtOpciones
{
    public const string Seccion = "Jwt";

    [Required] public string Emisor { get; init; } = "";
    [Required] public string Audiencia { get; init; } = "";

    /// <summary>Viene de user-secrets (local) o de una variable de entorno (servidor). Nunca del repo.</summary>
    [Required, MinLength(32, ErrorMessage = "La clave de firma debe tener al menos 32 caracteres (256 bits).")]
    public string ClaveFirma { get; init; } = "";

    [Range(1, 60)] public int MinutosAccessToken { get; init; } = 15;
    [Range(1, 30)] public int DiasRefreshToken { get; init; } = 7;
}
