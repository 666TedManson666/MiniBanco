using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Data;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Models;
using MiniBanco.Api.Seguridad;

namespace MiniBanco.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class DispositivosController(MiniBancoDbContext db, TimeProvider reloj) : ControllerBase
{
    /// <summary>
    /// Registra (o actualiza) el teléfono del usuario para recibir notificaciones push.
    /// PUT porque es idempotente: llamarlo varias veces con el mismo FID deja el mismo estado.
    /// La baja ocurre en el logout (ver AuthController).
    /// </summary>
    [HttpPut]
    public async Task<IActionResult> Registrar(RegistrarDispositivoRequest solicitud, CancellationToken ct)
    {
        var usuarioId = User.ObtenerUsuarioId();
        var ahora = reloj.GetUtcNow().UtcDateTime;

        // Si el FID ya existe (otro usuario usó antes este teléfono), lo reasignamos.
        var actualizados = await db.Dispositivos
            .Where(d => d.Fid == solicitud.Fid)
            .ExecuteUpdateAsync(s => s
                .SetProperty(d => d.UsuarioId, usuarioId)
                .SetProperty(d => d.ActualizadoUtc, ahora), ct);

        if (actualizados == 0)
        {
            db.Dispositivos.Add(new DispositivoUsuario { UsuarioId = usuarioId, Fid = solicitud.Fid, ActualizadoUtc = ahora });
            try
            {
                await db.SaveChangesAsync(ct);
            }
            catch (DbUpdateException)
            {
                // Dos registros simultáneos del mismo FID: el otro ganó la inserción; con
                // reasignarlo a este usuario queda el mismo resultado final.
                db.ChangeTracker.Clear();
                await db.Dispositivos
                    .Where(d => d.Fid == solicitud.Fid)
                    .ExecuteUpdateAsync(s => s
                        .SetProperty(d => d.UsuarioId, usuarioId)
                        .SetProperty(d => d.ActualizadoUtc, ahora), ct);
            }
        }

        return NoContent();
    }
}
