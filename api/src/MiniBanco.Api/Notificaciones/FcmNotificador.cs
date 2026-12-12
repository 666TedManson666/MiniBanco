using FirebaseAdmin;
using FirebaseAdmin.Messaging;
using Google.Apis.Auth.OAuth2;

namespace MiniBanco.Api.Notificaciones;

/// <summary>Envío real con Firebase Cloud Messaging (FCM HTTP v1, vía el SDK oficial de Admin).</summary>
public sealed class FcmNotificador(FirebaseMessaging mensajeria, ILogger<FcmNotificador> logger) : INotificadorPush
{
    /// <param name="rutaCredenciales">
    /// JSON de la cuenta de servicio de Firebase. Es un SECRETO (permite enviar avisos a todos
    /// tus usuarios): vive fuera del repositorio y su ruta se configura con user-secrets.
    /// </param>
    public static FcmNotificador Crear(string rutaCredenciales, ILogger<FcmNotificador> logger)
    {
        // CredentialFactory exige declarar el TIPO de credencial esperado. La API antigua
        // (GoogleCredential.FromFile) aceptaba cualquier tipo y está obsoleta por seguridad.
        var credencial = CredentialFactory
            .FromFile<ServiceAccountCredential>(rutaCredenciales)
            .ToGoogleCredential();
        var app = FirebaseApp.GetInstance("minibanco")
                  ?? FirebaseApp.Create(new AppOptions { Credential = credencial }, "minibanco");
        return new FcmNotificador(FirebaseMessaging.GetMessaging(app), logger);
    }

    public async Task<IReadOnlyCollection<string>> EnviarAsync(
        IReadOnlyList<string> fids, NotificacionPush notificacion, CancellationToken ct)
    {
        var mensaje = new MulticastMessage
        {
            Fids = fids, // Antes "Tokens" (registration tokens), hoy obsoleto.
            Notification = new Notification { Title = notificacion.Titulo, Body = notificacion.Cuerpo },
            Data = notificacion.Datos,
            Android = new AndroidConfig { Priority = Priority.High }
        };

        var respuesta = await mensajeria.SendEachForMulticastAsync(mensaje, ct);

        // Las respuestas vienen en el mismo orden que los FIDs enviados.
        var invalidos = new List<string>();
        for (var i = 0; i < respuesta.Responses.Count; i++)
        {
            var r = respuesta.Responses[i];
            if (r.IsSuccess) continue;
            if (r.Exception.MessagingErrorCode is MessagingErrorCode.Unregistered or MessagingErrorCode.InvalidArgument)
            {
                invalidos.Add(fids[i]);
            }
            else
            {
                logger.LogWarning(r.Exception, "FCM rechazó un envío ({Codigo})", r.Exception.MessagingErrorCode);
            }
        }

        logger.LogInformation("Push enviado: {Exitos} ok, {Fallos} con error", respuesta.SuccessCount, respuesta.FailureCount);
        return invalidos;
    }
}
