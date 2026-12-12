namespace MiniBanco.Api.Tests.Infraestructura;

/// <summary>Configuración que solo existe en las pruebas (nunca valores reales).</summary>
public static class ConfiguracionPruebas
{
    public const string PasswordUsuarios = "MiniBanco#2026";
    public const string EmailAna = "ana@minibanco.test";
    public const string EmailLuis = "luis@minibanco.test";

    public static readonly IReadOnlyDictionary<string, string> Valores = new Dictionary<string, string>
    {
        ["Jwt:ClaveFirma"] = "clave-de-pruebas-solo-para-tests-0123456789",
        ["Seguridad:LoginIntentosPorMinuto"] = "1000"
    };
}
