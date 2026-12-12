using System.Net;
using System.Net.Http.Json;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Tests.Infraestructura;
using static MiniBanco.Api.Tests.Infraestructura.ConfiguracionPruebas;

namespace MiniBanco.Api.Tests;

public class CuentasTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    [Fact]
    public async Task Ana_solo_ve_sus_cuentas_ordenadas_por_numero()
    {
        var cliente = await factory.CrearClienteAutenticadoAsync(EmailAna);

        var respuesta = await cliente.GetAsync("/api/cuentas");

        Assert.Equal(HttpStatusCode.OK, respuesta.StatusCode);
        var cuentas = await respuesta.Content.ReadFromJsonAsync<List<CuentaDto>>();
        Assert.Equal(["0401000001", "0402000002"], cuentas!.Select(c => c.Numero));
    }

    [Fact]
    public async Task Luis_no_ve_las_cuentas_de_Ana()
    {
        var cliente = await factory.CrearClienteAutenticadoAsync(EmailLuis);

        var cuentas = await cliente.GetFromJsonAsync<List<CuentaDto>>("/api/cuentas");

        Assert.Equal(["0401000003"], cuentas!.Select(c => c.Numero));
    }
}
