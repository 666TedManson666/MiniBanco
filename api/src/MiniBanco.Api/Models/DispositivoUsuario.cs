namespace MiniBanco.Api.Models;

/// <summary>
/// Teléfono donde el usuario tiene la sesión abierta. <see cref="Fid"/> es el Firebase Installation ID:
/// la "dirección" a la que FCM entrega los avisos de esa instalación de la app. Sustituye a los antiguos
/// "registration tokens" (obsoletos en FirebaseAdmin 3.7 y firebase_messaging 17).
/// </summary>
public class DispositivoUsuario
{
    public int Id { get; set; }
    public int UsuarioId { get; set; }
    public Usuario Usuario { get; set; } = null!;
    public required string Fid { get; set; }
    public DateTime ActualizadoUtc { get; set; }
}
