namespace MiniBanco.Api.Models;

public enum TipoCuenta
{
    Ahorro = 1,
    Corriente = 2
}

public class Cuenta
{
    public int Id { get; set; }
    public required string Numero { get; set; }
    public TipoCuenta Tipo { get; set; }
    public required string Moneda { get; set; }
    public decimal Saldo { get; set; }

    public int UsuarioId { get; set; }
    public Usuario? Usuario { get; set; }

    public List<Movimiento> Movimientos { get; set; } = [];
}
