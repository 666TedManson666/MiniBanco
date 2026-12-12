using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Data;

namespace MiniBanco.Api.Notificaciones;

/// <summary>
/// Proceso en segundo plano (como un Worker Service) que vacía la cola: busca los teléfonos
/// del usuario, envía el aviso y borra los tokens que FCM reporta como inválidos.
/// </summary>
public sealed class ServicioEnvioNotificaciones(
    ColaNotificaciones cola,
    IServiceScopeFactory scopes,
    INotificadorPush notificador,
    ILogger<ServicioEnvioNotificaciones> logger) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        await foreach (var aviso in cola.Lector.ReadAllAsync(stoppingToken))
        {
            try
            {
                await ProcesarAsync(aviso, stoppingToken);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                // Un aviso fallido no debe detener el servicio ni afectar a los siguientes.
                logger.LogError(ex, "No se pudo enviar la notificación al usuario {UsuarioId}", aviso.UsuarioId);
            }
        }
    }

    private async Task ProcesarAsync(AvisoPendiente aviso, CancellationToken ct)
    {
        // El BackgroundService es singleton y el DbContext es scoped: creamos un scope por aviso.
        await using var scope = scopes.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<MiniBancoDbContext>();

        var fids = await db.Dispositivos
            .Where(d => d.UsuarioId == aviso.UsuarioId)
            .Select(d => d.Fid)
            .ToListAsync(ct);
        if (fids.Count == 0) return;

        var invalidos = await notificador.EnviarAsync(fids, aviso.Notificacion, ct);
        if (invalidos.Count > 0)
        {
            await db.Dispositivos.Where(d => invalidos.Contains(d.Fid)).ExecuteDeleteAsync(ct);
            logger.LogInformation("Se eliminaron {Cantidad} dispositivo(s) que ya no están registrados", invalidos.Count);
        }
    }
}
