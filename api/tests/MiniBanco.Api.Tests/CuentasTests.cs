using System.Net;
using System.Net.Http.Json;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Tests.Infraestructura;

namespace MiniBanco.Api.Tests;

public class CuentasTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    [Fact]
    public async Task Listar_devuelve_las_cuentas_sembradas_ordenadas_por_numero()
    {
        var cliente = factory.CreateClient();

        var respuesta = await cliente.GetAsync("/api/cuentas");

        Assert.Equal(HttpStatusCode.OK, respuesta.StatusCode);
        var cuentas = await respuesta.Content.ReadFromJsonAsync<List<CuentaDto>>();
        Assert.NotNull(cuentas);
        Assert.Equal(["0401000001", "0401000003", "0402000002"], cuentas.Select(c => c.Numero));
    }
}
