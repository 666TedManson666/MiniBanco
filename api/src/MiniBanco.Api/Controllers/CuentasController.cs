using System.ComponentModel.DataAnnotations;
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

    /// <summary>Movimientos de una cuenta propia, del más reciente al más antiguo, paginados.</summary>
    [HttpGet("{id:int}/movimientos")]
    public async Task<ActionResult<IReadOnlyList<MovimientoDto>>> Movimientos(
        int id,
        [FromQuery, Range(1, int.MaxValue)] int pagina = 1,
        [FromQuery, Range(1, 100)] int tamano = 50,
        CancellationToken ct = default)
    {
        var usuarioId = User.ObtenerUsuarioId();

        // 404 (no 403) si la cuenta es de otro: no confirmamos que exista.
        var esPropia = await db.Cuentas.AnyAsync(c => c.Id == id && c.UsuarioId == usuarioId, ct);
        if (!esPropia) return NotFound();

        var movimientos = await db.Movimientos
            .Where(m => m.CuentaId == id)
            .OrderByDescending(m => m.FechaUtc).ThenByDescending(m => m.Id)
            .Skip((pagina - 1) * tamano)
            .Take(tamano)
            .Select(m => new MovimientoDto(
                m.Id, m.FechaUtc, m.Tipo.ToString(), m.Monto, m.SaldoPosterior, m.Descripcion, m.Referencia))
            .ToListAsync(ct);

        return Ok(movimientos);
    }
}
