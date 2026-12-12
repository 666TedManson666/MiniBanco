using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Models;

namespace MiniBanco.Api.Data;

/// <summary>
/// Datos de prueba fijos. Fechas y Ids constantes: si fueran dinámicos,
/// cada migración detectaría "cambios" y generaría basura.
/// </summary>
internal static class DatosSemilla
{
    public static void Aplicar(ModelBuilder modelBuilder)
    {
        // Contraseña de prueba de ambos usuarios: MiniBanco#2026 (solo datos de desarrollo).
        // Los hashes son fijos porque PasswordHasher usa una sal aleatoria en cada llamada.
        modelBuilder.Entity<Usuario>().HasData(
            new Usuario
            {
                Id = 1, Email = "ana@minibanco.test", NombreCompleto = "Ana Pérez",
                PasswordHash = "AQAAAAIAAYagAAAAEFMl4iMecUpa8CNHAU7UbqNL5hOGmLMqDvbw/x494H4CEAob9jtU1LINK+1cGPFNKw=="
            },
            new Usuario
            {
                Id = 2, Email = "luis@minibanco.test", NombreCompleto = "Luis Gómez",
                PasswordHash = "AQAAAAIAAYagAAAAEBkMz3i17HSL1SdOGGtOKCOji4rGzg34qbwTOwQtJAi3oVGWhLGXaSj376+r58FdrQ=="
            });

        modelBuilder.Entity<Cuenta>().HasData(
            new Cuenta { Id = 1, Numero = "0401000001", Tipo = TipoCuenta.Ahorro, Moneda = "USD", Saldo = 1250.00m, UsuarioId = 1 },
            new Cuenta { Id = 2, Numero = "0402000002", Tipo = TipoCuenta.Corriente, Moneda = "USD", Saldo = 300.50m, UsuarioId = 1 },
            new Cuenta { Id = 3, Numero = "0401000003", Tipo = TipoCuenta.Ahorro, Moneda = "USD", Saldo = 980.00m, UsuarioId = 2 });

        var dia = new DateTime(2026, 12, 1, 0, 0, 0, DateTimeKind.Utc);
        modelBuilder.Entity<Movimiento>().HasData(
            new Movimiento { Id = 1, CuentaId = 1, FechaUtc = dia.AddHours(9), Tipo = TipoMovimiento.Credito, Monto = 1500.00m, SaldoPosterior = 1500.00m, Descripcion = "Depósito de planilla" },
            new Movimiento { Id = 2, CuentaId = 1, FechaUtc = dia.AddDays(2).AddHours(14), Tipo = TipoMovimiento.Debito, Monto = 250.00m, SaldoPosterior = 1250.00m, Descripcion = "Pago de luz" },
            new Movimiento { Id = 3, CuentaId = 2, FechaUtc = dia.AddDays(1).AddHours(11), Tipo = TipoMovimiento.Credito, Monto = 300.50m, SaldoPosterior = 300.50m, Descripcion = "Transferencia recibida" },
            new Movimiento { Id = 4, CuentaId = 3, FechaUtc = dia.AddDays(3).AddHours(16), Tipo = TipoMovimiento.Credito, Monto = 980.00m, SaldoPosterior = 980.00m, Descripcion = "Depósito en efectivo" });
    }
}
