using System.Net.Http.Headers;
using System.Net.Http.Json;
using MiniBanco.Api.Dtos;

namespace MiniBanco.Api.Tests.Infraestructura;

public static class ClienteExtensions
{
    public static async Task<TokensResponse> LoginAsync(this HttpClient cliente, string email,
        string password = ConfiguracionPruebas.PasswordUsuarios)
    {
        var respuesta = await cliente.PostAsJsonAsync("/api/auth/login", new LoginRequest(email, password));
        respuesta.EnsureSuccessStatusCode();
        return (await respuesta.Content.ReadFromJsonAsync<TokensResponse>())!;
    }

    /// <summary>Crea un cliente con el header Authorization: Bearer ya puesto.</summary>
    public static async Task<HttpClient> CrearClienteAutenticadoAsync(this ApiFactory factory, string email)
    {
        var cliente = factory.CreateClient();
        var tokens = await cliente.LoginAsync(email);
        cliente.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", tokens.AccessToken);
        return cliente;
    }
}
