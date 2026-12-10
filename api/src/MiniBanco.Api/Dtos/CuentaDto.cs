namespace MiniBanco.Api.Dtos;

/// <summary>Lo que la API expone de una cuenta. Nunca devolvemos la entidad EF directamente.</summary>
public record CuentaDto(int Id, string Numero, string Tipo, string Moneda, decimal Saldo);
