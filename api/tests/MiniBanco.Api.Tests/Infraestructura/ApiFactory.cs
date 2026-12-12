using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using MiniBanco.Api.Data;

namespace MiniBanco.Api.Tests.Infraestructura;

/// <summary>
/// Levanta la API completa en memoria contra un SQL Server REAL con una base de datos
/// propia y desechable. Probamos contra SQL Server (y no contra un proveedor en memoria)
/// porque las transacciones, bloqueos e índices únicos son justo lo que queremos verificar.
/// </summary>
public class ApiFactory : WebApplicationFactory<Program>, IAsyncLifetime
{
    // Local: tu SQL Express. CI: la variable apunta al contenedor de SQL Server.
    private const string ServidorLocal =
        @"Server=.\SQLEXPRESS;Trusted_Connection=True;TrustServerCertificate=True";

    private readonly string _connectionString;

    public ApiFactory()
    {
        var servidor = Environment.GetEnvironmentVariable("MINIBANCO_TEST_SQL") ?? ServidorLocal;
        _connectionString = new SqlConnectionStringBuilder(servidor)
        {
            InitialCatalog = $"MiniBanco_Test_{Guid.NewGuid():N}"
        }.ConnectionString;
    }

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        builder.UseEnvironment("Testing");
        builder.UseSetting("ConnectionStrings:MiniBanco", _connectionString);
        foreach (var (clave, valor) in ConfiguracionPruebas.Valores)
        {
            builder.UseSetting(clave, valor);
        }
        ConfigurarAdicional(builder);
    }

    /// <summary>Punto de extensión para fábricas con configuración especial.</summary>
    protected virtual void ConfigurarAdicional(IWebHostBuilder builder) { }

    public async Task InitializeAsync()
    {
        await EsperarServidorAsync();
        await using var scope = Services.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<MiniBancoDbContext>();
        await db.Database.MigrateAsync(); // También prueba que las migraciones aplican.
    }

    async Task IAsyncLifetime.DisposeAsync()
    {
        await using (var scope = Services.CreateAsyncScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<MiniBancoDbContext>();
            await db.Database.EnsureDeletedAsync();
        }
        await base.DisposeAsync();
    }

    /// <summary>En CI el contenedor tarda unos segundos en aceptar conexiones.</summary>
    private async Task EsperarServidorAsync()
    {
        var master = new SqlConnectionStringBuilder(_connectionString) { InitialCatalog = "master" }.ConnectionString;
        for (var intento = 1; ; intento++)
        {
            try
            {
                await using var conexion = new SqlConnection(master);
                await conexion.OpenAsync();
                return;
            }
            catch (SqlException) when (intento < 30)
            {
                await Task.Delay(TimeSpan.FromSeconds(2));
            }
        }
    }
}
