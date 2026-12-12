using System.Diagnostics;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Mvc;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Seguridad;
using MiniBanco.Api.Servicios;

namespace MiniBanco.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public partial class TransferenciasController(TransferenciaService servicio) : ControllerBase
{
    public const string HeaderIdempotencia = "Idempotency-Key";

    [HttpPost]
    [ProducesResponseType<TransferenciaResponse>(StatusCodes.Status201Created)]
    public async Task<IActionResult> Crear(
        [FromHeader(Name = HeaderIdempotencia)] string? clave,
        TransferenciaRequest solicitud,
        CancellationToken ct)
    {
        if (clave is null || !FormatoClave().IsMatch(clave))
        {
            return Problem(statusCode: StatusCodes.Status400BadRequest,
                title: $"El header {HeaderIdempotencia} es obligatorio (8-64 caracteres: letras, números o guiones).");
        }

        var resultado = await servicio.EjecutarAsync(User.ObtenerUsuarioId(), clave, solicitud, ct);

        switch (resultado)
        {
            case ResultadoTransferencia.Exito exito:
                if (exito.Repetida) Response.Headers["Idempotent-Replayed"] = "true";
                return new ContentResult
                {
                    StatusCode = StatusCodes.Status201Created,
                    ContentType = "application/json",
                    Content = exito.Json
                };
            case ResultadoTransferencia.Error error:
                return Problem(statusCode: error.CodigoEstado, title: error.Titulo);
            default:
                throw new UnreachableException();
        }
    }

    [GeneratedRegex("^[A-Za-z0-9-]{8,64}$")]
    private static partial Regex FormatoClave();
}
