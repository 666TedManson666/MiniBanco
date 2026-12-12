namespace MiniBanco.Api.Tests.Infraestructura;

/// <summary>Configuración que solo existe en las pruebas (nunca valores reales).</summary>
public static class ConfiguracionPruebas
{
    public static readonly IReadOnlyDictionary<string, string> Valores = new Dictionary<string, string>();
}
