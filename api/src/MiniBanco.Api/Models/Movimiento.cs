namespace MiniBanco.Api.Models;

public enum TipoMovimiento
{
    Credito = 1,
    Debito = 2
}

public class Movimiento
{
    public long Id { get; set; }
    public int CuentaId { get; set; }
    public Cuenta? Cuenta { get; set; }

    public DateTime FechaUtc { get; set; }
    public TipoMovimiento Tipo { get; set; }
    public decimal Monto { get; set; }
    public decimal SaldoPosterior { get; set; }
    public required string Descripcion { get; set; }

    /// <summary>Une el débito y el crédito de una misma transferencia.</summary>
    public Guid? Referencia { get; set; }
}
