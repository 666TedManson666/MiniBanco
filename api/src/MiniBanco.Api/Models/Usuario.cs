namespace MiniBanco.Api.Models;

public class Usuario
{
    public int Id { get; set; }
    public required string Email { get; set; }
    public required string NombreCompleto { get; set; }

    /// <summary>Hash PBKDF2 (PasswordHasher de ASP.NET Core Identity). Nunca la contraseña.</summary>
    public required string PasswordHash { get; set; }

    public List<Cuenta> Cuentas { get; set; } = [];
}
