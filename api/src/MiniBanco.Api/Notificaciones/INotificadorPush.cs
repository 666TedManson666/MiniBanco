namespace MiniBanco.Api.Notificaciones;

public record NotificacionPush(string Titulo, string Cuerpo, IReadOnlyDictionary<string, string> Datos);

/// <summary>
/// Envía una notificación a varios teléfonos. Interfaz para poder cambiar Firebase por un
/// registro en log (sin credenciales) o por un doble en las pruebas.
/// </summary>
public interface INotificadorPush
{
    /// <param name="fids">Firebase Installation IDs de los teléfonos destino.</param>
    /// <returns>FIDs que ya no están registrados (app desinstalada o sesión cerrada): hay que borrarlos.</returns>
    Task<IReadOnlyCollection<string>> EnviarAsync(
        IReadOnlyList<string> fids, NotificacionPush notificacion, CancellationToken ct);
}
