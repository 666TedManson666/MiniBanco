using System.Net;
using System.Net.Http.Json;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Tests.Infraestructura;
using static MiniBanco.Api.Tests.Infraestructura.ConfiguracionPruebas;

namespace MiniBanco.Api.Tests;

/// <summary>
/// Cuentas sembradas: Ana tiene 1 (0401000001, 1250.00) y 2 (0402000002, 300.50); Luis tiene 3 (0401000003, 980.00).
/// Cada clase de pruebas tiene su propia base de datos, pero las pruebas de esta clase la comparten:
/// por eso cada prueba mide saldos ANTES y DESPUÉS en lugar de asumir valores fijos.
/// </summary>
public class TransferenciasTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private const string CuentaLuis = "0401000003";

    [Fact]
    public async Task Transferencia_valida_debita_acredita_y_registra_dos_movimientos()
    {
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);
        var luis = await factory.CrearClienteAutenticadoAsync(EmailLuis);
        var saldoAnaAntes = await SaldoAsync(ana, 1);
        var saldoLuisAntes = await SaldoAsync(luis, 3);

        var respuesta = await TransferirAsync(ana, NuevaClave(), new(1, CuentaLuis, 100.25m, "Pago almuerzo"));

        Assert.Equal(HttpStatusCode.Created, respuesta.StatusCode);
        var cuerpo = (await respuesta.Content.ReadFromJsonAsync<TransferenciaResponse>())!;
        Assert.Equal(saldoAnaAntes - 100.25m, cuerpo.SaldoOrigen);
        Assert.Equal(saldoAnaAntes - 100.25m, await SaldoAsync(ana, 1));
        Assert.Equal(saldoLuisAntes + 100.25m, await SaldoAsync(luis, 3));

        var movAna = (await ana.GetFromJsonAsync<List<MovimientoDto>>("/api/cuentas/1/movimientos"))![0];
        var movLuis = (await luis.GetFromJsonAsync<List<MovimientoDto>>("/api/cuentas/3/movimientos"))![0];
        Assert.Equal(("Debito", "Pago almuerzo"), (movAna.Tipo, movAna.Descripcion));
        Assert.Equal(("Credito", "Transferencia de ****0001"), (movLuis.Tipo, movLuis.Descripcion));
        Assert.Equal(cuerpo.Referencia, movAna.Referencia);
        Assert.Equal(cuerpo.Referencia, movLuis.Referencia);
    }

    [Fact]
    public async Task Repetir_la_misma_clave_no_cobra_dos_veces_y_devuelve_la_misma_respuesta()
    {
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);
        var saldoAntes = await SaldoAsync(ana, 1);
        var clave = NuevaClave();
        var solicitud = new TransferenciaRequest(1, CuentaLuis, 10m, null);

        var primera = await TransferirAsync(ana, clave, solicitud);
        var segunda = await TransferirAsync(ana, clave, solicitud);

        Assert.Equal(HttpStatusCode.Created, segunda.StatusCode);
        Assert.True(segunda.Headers.Contains("Idempotent-Replayed"));
        Assert.Equal(await primera.Content.ReadAsStringAsync(), await segunda.Content.ReadAsStringAsync());
        Assert.Equal(saldoAntes - 10m, await SaldoAsync(ana, 1));
    }

    [Fact]
    public async Task Peticiones_simultaneas_con_la_misma_clave_ejecutan_una_sola_transferencia()
    {
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);
        var saldoAntes = await SaldoAsync(ana, 1);
        var clave = NuevaClave();
        var solicitud = new TransferenciaRequest(1, CuentaLuis, 5m, null);

        var respuestas = await Task.WhenAll(Enumerable.Range(0, 8).Select(_ => TransferirAsync(ana, clave, solicitud)));

        Assert.All(respuestas, r => Assert.Equal(HttpStatusCode.Created, r.StatusCode));
        Assert.Equal(saldoAntes - 5m, await SaldoAsync(ana, 1));
    }

    [Fact]
    public async Task Transferencias_simultaneas_nunca_dejan_el_saldo_en_negativo()
    {
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);
        var saldoAntes = await SaldoAsync(ana, 2);
        var posibles = (int)(saldoAntes / 50m);

        var respuestas = await Task.WhenAll(Enumerable.Range(0, posibles + 4)
            .Select(_ => TransferirAsync(ana, NuevaClave(), new(2, CuentaLuis, 50m, null))));

        Assert.Equal(posibles, respuestas.Count(r => r.StatusCode == HttpStatusCode.Created));
        Assert.Equal(4, respuestas.Count(r => r.StatusCode == HttpStatusCode.UnprocessableEntity));
        Assert.Equal(saldoAntes - posibles * 50m, await SaldoAsync(ana, 2));
    }

    [Fact]
    public async Task Misma_clave_con_otros_datos_responde_422()
    {
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);
        var clave = NuevaClave();
        await TransferirAsync(ana, clave, new(1, CuentaLuis, 1m, null));

        var respuesta = await TransferirAsync(ana, clave, new(1, CuentaLuis, 999m, null));

        Assert.Equal(HttpStatusCode.UnprocessableEntity, respuesta.StatusCode);
    }

    [Fact]
    public async Task Fondos_insuficientes_responde_422_y_no_toca_el_saldo()
    {
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);
        var saldoAntes = await SaldoAsync(ana, 1);

        var respuesta = await TransferirAsync(ana, NuevaClave(), new(1, CuentaLuis, 9_999m, null));

        Assert.Equal(HttpStatusCode.UnprocessableEntity, respuesta.StatusCode);
        Assert.Equal(saldoAntes, await SaldoAsync(ana, 1));
    }

    [Fact]
    public async Task No_se_puede_transferir_desde_la_cuenta_de_otro_usuario()
    {
        var luis = await factory.CrearClienteAutenticadoAsync(EmailLuis);

        var respuesta = await TransferirAsync(luis, NuevaClave(), new(1, CuentaLuis, 1m, null));

        Assert.Equal(HttpStatusCode.NotFound, respuesta.StatusCode);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-5)]
    [InlineData(1.234)]
    [InlineData(10_000.01)]
    public async Task Montos_invalidos_responden_400(double monto)
    {
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);

        var respuesta = await TransferirAsync(ana, NuevaClave(), new(1, CuentaLuis, (decimal)monto, null));

        Assert.Equal(HttpStatusCode.BadRequest, respuesta.StatusCode);
    }

    [Theory]
    [InlineData(null)]
    [InlineData("corta")]
    [InlineData("con espacios no valida")]
    public async Task Sin_clave_de_idempotencia_valida_responde_400(string? clave)
    {
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);

        var respuesta = await TransferirAsync(ana, clave, new(1, CuentaLuis, 1m, null));

        Assert.Equal(HttpStatusCode.BadRequest, respuesta.StatusCode);
    }

    [Fact]
    public async Task Cuenta_destino_inexistente_o_igual_al_origen_se_rechaza()
    {
        var ana = await factory.CrearClienteAutenticadoAsync(EmailAna);

        var inexistente = await TransferirAsync(ana, NuevaClave(), new(1, "0999999999", 1m, null));
        var misma = await TransferirAsync(ana, NuevaClave(), new(1, "0401000001", 1m, null));

        Assert.Equal(HttpStatusCode.NotFound, inexistente.StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, misma.StatusCode);
    }

    [Fact]
    public async Task Movimientos_de_una_cuenta_ajena_responden_404()
    {
        var luis = await factory.CrearClienteAutenticadoAsync(EmailLuis);

        var respuesta = await luis.GetAsync("/api/cuentas/1/movimientos");

        Assert.Equal(HttpStatusCode.NotFound, respuesta.StatusCode);
    }

    private static string NuevaClave() => Guid.NewGuid().ToString();

    private static Task<HttpResponseMessage> TransferirAsync(HttpClient cliente, string? clave, TransferenciaRequest solicitud)
    {
        var peticion = new HttpRequestMessage(HttpMethod.Post, "/api/transferencias")
        {
            Content = JsonContent.Create(solicitud)
        };
        if (clave is not null) peticion.Headers.Add("Idempotency-Key", clave);
        return cliente.SendAsync(peticion);
    }

    private static async Task<decimal> SaldoAsync(HttpClient cliente, int cuentaId)
    {
        var cuentas = await cliente.GetFromJsonAsync<List<CuentaDto>>("/api/cuentas");
        return cuentas!.Single(c => c.Id == cuentaId).Saldo;
    }
}
