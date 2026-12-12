namespace MiniBanco.Api.Dtos;

public record MovimientoDto(
    long Id,
    DateTime FechaUtc,
    string Tipo,
    decimal Monto,
    decimal SaldoPosterior,
    string Descripcion,
    Guid? Referencia);
