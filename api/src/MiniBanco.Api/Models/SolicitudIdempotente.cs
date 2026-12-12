namespace MiniBanco.Api.Models;

/// <summary>
/// Registro de una operación ya ejecutada, identificada por la clave que envía el cliente
/// (header Idempotency-Key). Si llega de nuevo la misma clave, devolvemos la respuesta guardada
/// en lugar de ejecutar otra vez: un reintento por mala señal NO cobra dos veces.
/// </summary>
public class SolicitudIdempotente
{
    public long Id { get; set; }
    public int UsuarioId { get; set; }
    public required string Clave { get; set; }

    /// <summary>SHA-256 del cuerpo: detecta la misma clave reutilizada con otros datos.</summary>
    public required string HashSolicitud { get; set; }

    public int CodigoEstado { get; set; }
    public required string CuerpoRespuesta { get; set; }
    public DateTime CreadoUtc { get; set; }
}
