using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.TestHost;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using MiniBanco.Api.Data;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Notificaciones;
using MiniBanco.Api.Tests.Infraestructura;
using static MiniBanco.Api.Tests.Infraestructura.ConfiguracionPruebas;

namespace MiniBanco.Api.Tests;

/// <summary>API con Firebase sustituido por un doble que registra los envíos.</summary>
public class ApiFactoryConNotificador : ApiFactory
{
    public NotificadorFalso Notificador { get; } = new();

    protected override void ConfigurarAdicional(IWebHostBuilder builder) =>
        builder.ConfigureTestServices(s => s.AddSingleton<INotificadorPush>(Notificador));
}

public class NotificacionesTests(ApiFactoryConNotificador factory) : IClassFixture<ApiFactoryConNotificador>
{
    private const string CuentaLuis = "0401000003";

    [Fact]
    public async Task Una_transferencia_avisa_al_que_envia_y_al_que_recibe()
    {
        var (ana, fidAna) = await ClienteConDispositivoAsync(EmailAna);
        var (_, fidLuis) = await ClienteConDispositivoAsync(EmailLuis);

        var transferencia = await TransferirAsync(ana, Guid.NewGuid().ToString(), 12.5m);

        var avisoAna = await factory.Notificador.EsperarEnvioAsync(fidAna, DeLaTransferencia(transferencia));
        var avisoLuis = await factory.Notificador.EsperarEnvioAsync(fidLuis, DeLaTransferencia(transferencia));
        Assert.Equal("Transferencia enviada", avisoAna.Notificacion.Titulo);
        Assert.Equal("Enviaste USD 12.50 a la cuenta ****0003.", avisoAna.Notificacion.Cuerpo);
        Assert.Equal("Recibiste una transferencia", avisoLuis.Notificacion.Titulo);
        Assert.Equal("Recibiste USD 12.50 de la cuenta ****0001.", avisoLuis.Notificacion.Cuerpo);
    }

    [Fact]
    public async Task Repetir_la_transferencia_con_la_misma_clave_no_vuelve_a_avisar()
    {
        var (ana, fidAna) = await ClienteConDispositivoAsync(EmailAna);
        var clave = Guid.NewGuid().ToString();

        var primera = await TransferirAsync(ana, clave, 1m);
        await factory.Notificador.EsperarEnvioAsync(fidAna, DeLaTransferencia(primera));
        await TransferirAsync(ana, clave, 1m); // reintento: misma respuesta, sin aviso
        // La cola es FIFO: cuando llegue el aviso de una transferencia POSTERIOR, el del
        // reintento ya habría llegado si existiera.
        var siguiente = await TransferirAsync(ana, Guid.NewGuid().ToString(), 1m);
        await factory.Notificador.EsperarEnvioAsync(fidAna, DeLaTransferencia(siguiente));

        var dePrimera = DeLaTransferencia(primera);
        Assert.Single(factory.Notificador.EnviosA(fidAna), e => dePrimera(e));
    }

    [Fact]
    public async Task Si_otro_usuario_inicia_sesion_en_el_telefono_el_dispositivo_pasa_a_ser_suyo()
    {
        var (_, fid) = await ClienteConDispositivoAsync(EmailAna);
        var luis = await factory.CrearClienteAutenticadoAsync(EmailLuis);

        Assert.Equal(HttpStatusCode.NoContent, (await RegistrarAsync(luis, fid)).StatusCode);

        Assert.Equal(await IdUsuarioAsync(EmailLuis), await DuenoDelDispositivoAsync(fid));
        Assert.Equal(1, await ContarDispositivosAsync(fid));
    }

    [Fact]
    public async Task Cerrar_sesion_con_el_FID_da_de_baja_el_telefono()
    {
        var cliente = factory.CreateClient();
        var tokens = await cliente.LoginAsync(EmailAna);
        cliente.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", tokens.AccessToken);
        var fid = NuevoFid();
        await RegistrarAsync(cliente, fid);

        var logout = await cliente.PostAsJsonAsync("/api/auth/logout", new LogoutRequest(tokens.RefreshToken, fid));

        Assert.Equal(HttpStatusCode.NoContent, logout.StatusCode);
        Assert.Equal(0, await ContarDispositivosAsync(fid));
    }

    [Fact]
    public async Task Cerrar_sesion_no_puede_dar_de_baja_el_telefono_de_otro_usuario()
    {
        var (_, fidLuis) = await ClienteConDispositivoAsync(EmailLuis);
        var tokensAna = await factory.CreateClient().LoginAsync(EmailAna);

        await factory.CreateClient().PostAsJsonAsync("/api/auth/logout", new LogoutRequest(tokensAna.RefreshToken, fidLuis));

        Assert.Equal(1, await ContarDispositivosAsync(fidLuis));
    }

    [Fact]
    public async Task Los_FIDs_que_Firebase_reporta_como_no_registrados_se_eliminan()
    {
        var (ana, fid) = await ClienteConDispositivoAsync(EmailAna);
        factory.Notificador.FidsInvalidos[fid] = true;

        await TransferirAsync(ana, Guid.NewGuid().ToString(), 1m);
        await factory.Notificador.EsperarEnvioAsync(fid);

        var eliminado = await Esperar.HastaQueAsync(async () =>
            await ContarDispositivosAsync(fid) == 0 ? "sí" : null);
        Assert.NotNull(eliminado);
    }

    [Fact]
    public async Task Registrar_un_dispositivo_requiere_sesion_y_un_FID_valido()
    {
        var anonimo = await RegistrarAsync(factory.CreateClient(), NuevoFid());
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);
        var vacio = await RegistrarAsync(ana, "");

        Assert.Equal(HttpStatusCode.Unauthorized, anonimo.StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, vacio.StatusCode);
    }

    // --- utilidades ---

    private static string NuevoFid() => $"fid-{Guid.NewGuid():N}";

    private static Func<EnvioRegistrado, bool> DeLaTransferencia(TransferenciaResponse t) =>
        e => e.Notificacion.Datos["referencia"] == t.Referencia.ToString();

    private static Task<HttpResponseMessage> RegistrarAsync(HttpClient cliente, string fid) =>
        cliente.PutAsJsonAsync("/api/dispositivos", new RegistrarDispositivoRequest(fid));

    private async Task<(HttpClient Cliente, string Fid)> ClienteConDispositivoAsync(string email)
    {
        var cliente = await factory.CrearClienteAutenticadoAsync(email);
        var fid = NuevoFid();
        (await RegistrarAsync(cliente, fid)).EnsureSuccessStatusCode();
        return (cliente, fid);
    }

    private static async Task<TransferenciaResponse> TransferirAsync(HttpClient cliente, string clave, decimal monto)
    {
        using var solicitud = new HttpRequestMessage(HttpMethod.Post, "/api/transferencias")
        {
            Content = JsonContent.Create(new TransferenciaRequest(1, CuentaLuis, monto, null))
        };
        solicitud.Headers.Add("Idempotency-Key", clave);
        var respuesta = await cliente.SendAsync(solicitud);
        respuesta.EnsureSuccessStatusCode();
        return (await respuesta.Content.ReadFromJsonAsync<TransferenciaResponse>())!;
    }

    private async Task<T> ConsultarAsync<T>(Func<MiniBancoDbContext, Task<T>> consulta)
    {
        await using var scope = factory.Services.CreateAsyncScope();
        return await consulta(scope.ServiceProvider.GetRequiredService<MiniBancoDbContext>());
    }

    private Task<int> ContarDispositivosAsync(string fid) =>
        ConsultarAsync(db => db.Dispositivos.CountAsync(d => d.Fid == fid));

    private Task<int> DuenoDelDispositivoAsync(string fid) =>
        ConsultarAsync(db => db.Dispositivos.Where(d => d.Fid == fid).Select(d => d.UsuarioId).SingleAsync());

    private Task<int> IdUsuarioAsync(string email) =>
        ConsultarAsync(db => db.Usuarios.Where(u => u.Email == email).Select(u => u.Id).SingleAsync());
}
