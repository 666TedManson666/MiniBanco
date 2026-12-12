using System.Collections.Concurrent;
using MiniBanco.Api.Notificaciones;

namespace MiniBanco.Api.Tests.Infraestructura;

public record EnvioRegistrado(string Fid, NotificacionPush Notificacion);

/// <summary>
/// Doble de prueba de Firebase: guarda lo que se "envió" para poder comprobarlo.
/// El envío real ocurre en segundo plano, por eso las pruebas ESPERAN (con un límite).
/// </summary>
public sealed class NotificadorFalso : INotificadorPush
{
    private readonly ConcurrentQueue<EnvioRegistrado> _envios = new();

    /// <summary>FIDs que este "Firebase" reportará como ya no registrados.</summary>
    public ConcurrentDictionary<string, bool> FidsInvalidos { get; } = new();

    public IReadOnlyList<EnvioRegistrado> EnviosA(string fid) => _envios.Where(e => e.Fid == fid).ToList();

    public Task<IReadOnlyCollection<string>> EnviarAsync(
        IReadOnlyList<string> fids, NotificacionPush notificacion, CancellationToken ct)
    {
        foreach (var fid in fids) _envios.Enqueue(new EnvioRegistrado(fid, notificacion));
        IReadOnlyCollection<string> invalidos = fids.Where(FidsInvalidos.ContainsKey).ToList();
        return Task.FromResult(invalidos);
    }

    public async Task<EnvioRegistrado> EsperarEnvioAsync(string fid, Func<EnvioRegistrado, bool>? condicion = null)
    {
        var envio = await Esperar.HastaQueAsync(() =>
            Task.FromResult(_envios.FirstOrDefault(e => e.Fid == fid && (condicion?.Invoke(e) ?? true))));
        return envio ?? throw new TimeoutException($"No llegó ninguna notificación al dispositivo {fid}.");
    }
}

public static class Esperar
{
    /// <summary>Reintenta cada 50 ms durante 10 s hasta que la función devuelva algo distinto de null.</summary>
    public static async Task<T?> HastaQueAsync<T>(Func<Task<T?>> obtener) where T : class
    {
        var limite = DateTime.UtcNow.AddSeconds(10);
        while (DateTime.UtcNow < limite)
        {
            if (await obtener() is { } valor) return valor;
            await Task.Delay(50);
        }
        return null;
    }
}
