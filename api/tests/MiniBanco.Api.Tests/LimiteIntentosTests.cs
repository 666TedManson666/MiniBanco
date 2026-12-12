using System.Net;
using System.Net.Http.Json;
using Microsoft.AspNetCore.Hosting;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Tests.Infraestructura;
using static MiniBanco.Api.Tests.Infraestructura.ConfiguracionPruebas;

namespace MiniBanco.Api.Tests;

/// <summary>API con el límite real de intentos de login (bajo) para comprobar la protección.</summary>
public class ApiFactoryLimiteEstricto : ApiFactory
{
    protected override void ConfigurarAdicional(IWebHostBuilder builder) =>
        builder.UseSetting("Seguridad:LoginIntentosPorMinuto", "3");
}

public class LimiteIntentosTests(ApiFactoryLimiteEstricto factory) : IClassFixture<ApiFactoryLimiteEstricto>
{
    [Fact]
    public async Task Superar_los_intentos_de_login_responde_429_con_ProblemDetails_y_Retry_After()
    {
        var cliente = factory.CreateClient();
        var solicitud = new LoginRequest(EmailAna, "incorrecta");

        for (var i = 0; i < 3; i++)
        {
            var permitido = await cliente.PostAsJsonAsync("/api/auth/login", solicitud);
            Assert.Equal(HttpStatusCode.Unauthorized, permitido.StatusCode);
        }

        var bloqueado = await cliente.PostAsJsonAsync("/api/auth/login", solicitud);

        Assert.Equal(HttpStatusCode.TooManyRequests, bloqueado.StatusCode);
        Assert.Equal("60", bloqueado.Headers.GetValues("Retry-After").Single());
        Assert.Equal("application/problem+json", bloqueado.Content.Headers.ContentType?.MediaType);
        Assert.Contains("Demasiados intentos", await bloqueado.Content.ReadAsStringAsync());
    }
}
