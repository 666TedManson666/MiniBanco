using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Data;

var builder = WebApplication.CreateBuilder(args);

var connectionString = builder.Configuration.GetConnectionString("MiniBanco")
    ?? throw new InvalidOperationException("Falta la cadena de conexión 'MiniBanco'.");

builder.Services.AddDbContext<MiniBancoDbContext>(options =>
    options.UseSqlServer(connectionString));

builder.Services.AddControllers();
builder.Services.AddOpenApi();

var app = builder.Build();

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

app.UseHttpsRedirection();
app.UseAuthorization();
app.MapControllers();

app.Run();
