using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Data;
using MiniBanco.Api.Dtos;

namespace MiniBanco.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class CuentasController(MiniBancoDbContext db) : ControllerBase
{
    // TEMPORAL (Fase 1): devuelve TODAS las cuentas.
    // En la Fase 3 se filtrará por el usuario del JWT; dejar esto así sería una fuga de datos.
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<CuentaDto>>> Listar(CancellationToken ct)
    {
        var cuentas = await db.Cuentas
            .OrderBy(c => c.Numero)
            .Select(c => new CuentaDto(c.Id, c.Numero, c.Tipo.ToString(), c.Moneda, c.Saldo))
            .ToListAsync(ct);

        return Ok(cuentas);
    }
}
