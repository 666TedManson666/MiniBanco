namespace MiniBanco.Api.Seguridad;

public static class PoliticasLimite
{
    /// <summary>Limita intentos de login/refresh por IP para frenar ataques de fuerza bruta.</summary>
    public const string Login = "login";
}
