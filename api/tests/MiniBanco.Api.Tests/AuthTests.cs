using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Tests.Infraestructura;
using static MiniBanco.Api.Tests.Infraestructura.ConfiguracionPruebas;

namespace MiniBanco.Api.Tests;

public class AuthTests(ApiFactory factory) : IClassFixture<ApiFactory>
{
    private readonly HttpClient _cliente = factory.CreateClient();

    [Fact]
    public async Task Login_correcto_devuelve_access_y_refresh_token()
    {
        var tokens = await _cliente.LoginAsync(EmailAna);

        Assert.False(string.IsNullOrWhiteSpace(tokens.AccessToken));
        Assert.False(string.IsNullOrWhiteSpace(tokens.RefreshToken));
        Assert.Equal("Ana Pérez", tokens.NombreCompleto);
        Assert.True(tokens.AccessTokenExpiraUtc < tokens.RefreshTokenExpiraUtc);
    }

    [Theory]
    [InlineData(EmailAna, "incorrecta")]          // contraseña mala
    [InlineData("nadie@minibanco.test", PasswordUsuarios)] // usuario inexistente
    public async Task Login_fallido_responde_401_con_el_mismo_mensaje(string email, string password)
    {
        var respuesta = await _cliente.PostAsJsonAsync("/api/auth/login", new LoginRequest(email, password));

        Assert.Equal(HttpStatusCode.Unauthorized, respuesta.StatusCode);
        Assert.Contains("Credenciales inválidas.", await respuesta.Content.ReadAsStringAsync());
    }

    [Fact]
    public async Task Endpoint_protegido_sin_token_responde_401()
    {
        var respuesta = await _cliente.GetAsync("/api/cuentas");
        Assert.Equal(HttpStatusCode.Unauthorized, respuesta.StatusCode);
    }

    [Fact]
    public async Task Token_con_firma_alterada_es_rechazado()
    {
        var tokens = await _cliente.LoginAsync(EmailAna);
        var alterado = tokens.AccessToken[..^4] + "AAAA";
        using var peticion = new HttpRequestMessage(HttpMethod.Get, "/api/cuentas");
        peticion.Headers.Authorization = new AuthenticationHeaderValue("Bearer", alterado);

        var respuesta = await _cliente.SendAsync(peticion);

        Assert.Equal(HttpStatusCode.Unauthorized, respuesta.StatusCode);
    }

    [Fact]
    public async Task Refresh_rota_el_token_y_el_anterior_deja_de_servir()
    {
        var login = await _cliente.LoginAsync(EmailAna);

        var nuevo = await RefrescarAsync(login.RefreshToken);
        Assert.Equal(HttpStatusCode.OK, nuevo.StatusCode);
        var tokensNuevos = (await nuevo.Content.ReadFromJsonAsync<TokensResponse>())!;
        Assert.NotEqual(login.RefreshToken, tokensNuevos.RefreshToken);

        var reuso = await RefrescarAsync(login.RefreshToken);
        Assert.Equal(HttpStatusCode.Unauthorized, reuso.StatusCode);
    }

    [Fact]
    public async Task Reusar_un_token_rotado_revoca_toda_la_familia()
    {
        var login = await _cliente.LoginAsync(EmailAna);
        var legitimo = (await (await RefrescarAsync(login.RefreshToken)).Content.ReadFromJsonAsync<TokensResponse>())!;

        // Un atacante usa el token viejo que robó...
        await RefrescarAsync(login.RefreshToken);

        // ...y ahora tampoco sirve el token del cliente legítimo: la sesión entera quedó revocada.
        var respuesta = await RefrescarAsync(legitimo.RefreshToken);
        Assert.Equal(HttpStatusCode.Unauthorized, respuesta.StatusCode);
    }

    [Fact]
    public async Task Logout_revoca_el_refresh_token()
    {
        var login = await _cliente.LoginAsync(EmailLuis);

        var logout = await _cliente.PostAsJsonAsync("/api/auth/logout", new RefreshRequest(login.RefreshToken));
        Assert.Equal(HttpStatusCode.NoContent, logout.StatusCode);

        var respuesta = await RefrescarAsync(login.RefreshToken);
        Assert.Equal(HttpStatusCode.Unauthorized, respuesta.StatusCode);
    }

    private Task<HttpResponseMessage> RefrescarAsync(string refreshToken) =>
        _cliente.PostAsJsonAsync("/api/auth/refresh", new RefreshRequest(refreshToken));
}
