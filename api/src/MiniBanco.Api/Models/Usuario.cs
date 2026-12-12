namespace MiniBanco.Api.Models;

public class Usuario
{
    public int Id { get; set; }
    public required string Email { get; set; }
    public required string NombreCompleto { get; set; }

    public List<Cuenta> Cuentas { get; set; } = [];
}
