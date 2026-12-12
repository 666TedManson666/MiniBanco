namespace MiniBanco.Api.Models;

public static class MotivoRevocacion
{
    public const string Rotado = "Rotado";
    public const string Logout = "Logout";
    public const string ReusoDetectado = "ReusoDetectado";
}

/// <summary>
/// Refresh token persistido. Guardamos SOLO su hash SHA-256: si alguien roba la base de datos,
/// no obtiene tokens utilizables (igual que con las contraseñas).
/// </summary>
public class RefreshToken
{
    public long Id { get; set; }
    public int UsuarioId { get; set; }
    public Usuario? Usuario { get; set; }

    public required string TokenHash { get; set; }

    /// <summary>Todos los tokens nacidos de un mismo login comparten familia (para detectar reuso).</summary>
    public Guid FamiliaId { get; set; }

    public DateTime CreadoUtc { get; set; }
    public DateTime ExpiraUtc { get; set; }
    public DateTime? RevocadoUtc { get; set; }
    public string? Motivo { get; set; }
}
