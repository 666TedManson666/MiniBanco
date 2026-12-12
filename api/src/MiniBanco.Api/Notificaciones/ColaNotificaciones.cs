using System.Threading.Channels;

namespace MiniBanco.Api.Notificaciones;

public record AvisoPendiente(int UsuarioId, NotificacionPush Notificacion);

/// <summary>
/// Cola en memoria entre la transferencia (productor) y el servicio de envío (consumidor).
/// La transferencia NO espera a Firebase: si FCM tarda o falla, el dinero ya se movió y
/// el usuario recibe su respuesta igual. Channel es el equivalente moderno de BlockingCollection.
/// </summary>
public sealed class ColaNotificaciones(ILogger<ColaNotificaciones> logger)
{
    // Acotada: si se acumulan miles de avisos (FCM caído), no crecemos la memoria sin límite.
    private readonly Channel<AvisoPendiente> _canal = Channel.CreateBounded<AvisoPendiente>(
        new BoundedChannelOptions(1_000) { SingleReader = true, FullMode = BoundedChannelFullMode.DropWrite });

    public ChannelReader<AvisoPendiente> Lector => _canal.Reader;

    public void Encolar(int usuarioId, NotificacionPush notificacion)
    {
        if (!_canal.Writer.TryWrite(new AvisoPendiente(usuarioId, notificacion)))
        {
            logger.LogWarning("Cola de notificaciones llena: se descartó un aviso");
        }
    }
}
