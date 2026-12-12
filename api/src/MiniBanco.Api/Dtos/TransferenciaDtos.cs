using System.ComponentModel.DataAnnotations;

namespace MiniBanco.Api.Dtos;

public record TransferenciaRequest(
    [Range(1, int.MaxValue)] int CuentaOrigenId,
    [Required, RegularExpression(@"^\d{10}$", ErrorMessage = "El número de cuenta tiene 10 dígitos.")]
    string NumeroCuentaDestino,
    decimal Monto, // Se valida en el servicio (rango y máximo 2 decimales).
    [MaxLength(100)] string? Descripcion);

public record TransferenciaResponse(
    Guid Referencia,
    int CuentaOrigenId,
    string NumeroCuentaDestino,
    decimal Monto,
    decimal SaldoOrigen,
    DateTime FechaUtc);
