using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Data;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Seguridad;

namespace MiniBanco.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class CuentasController(MiniBancoDbContext db) : ControllerBase
{
    /// <summary>Solo las cuentas del usuario del token (evita BOLA: ver datos de otros).</summary>
    [HttpGet]
    public async Task<ActionResult<IReadOnlyList<CuentaDto>>> Listar(CancellationToken ct)
    {
        var usuarioId = User.ObtenerUsuarioId();

        var cuentas = await db.Cuentas
            .Where(c => c.UsuarioId == usuarioId)
            .OrderBy(c => c.Numero)
            .Select(c => new CuentaDto(c.Id, c.Numero, c.Tipo.ToString(), c.Moneda, c.Saldo))
            .ToListAsync(ct);

        return Ok(cuentas);
    }
}
