namespace MiniBanco.Api.Notificaciones;

/// <summary>
/// Se usa cuando no hay credenciales de Firebase configuradas: la API funciona igual y el
/// aviso queda en el log. Así el proyecto corre sin depender de una cuenta de Firebase.
/// </summary>
public sealed class NotificadorSoloRegistro(ILogger<NotificadorSoloRegistro> logger) : INotificadorPush
{
    public Task<IReadOnlyCollection<string>> EnviarAsync(
        IReadOnlyList<string> fids, NotificacionPush notificacion, CancellationToken ct)
    {
        // No registramos los FIDs: identifican el teléfono de una persona.
        logger.LogInformation("Push simulado (Firebase no configurado) a {Cantidad} dispositivo(s): {Titulo} - {Cuerpo}",
            fids.Count, notificacion.Titulo, notificacion.Cuerpo);
        return Task.FromResult<IReadOnlyCollection<string>>([]);
    }
}
