using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Models;

namespace MiniBanco.Api.Data;

public class MiniBancoDbContext(DbContextOptions<MiniBancoDbContext> options) : DbContext(options)
{
    public DbSet<Usuario> Usuarios => Set<Usuario>();
    public DbSet<Cuenta> Cuentas => Set<Cuenta>();
    public DbSet<Movimiento> Movimientos => Set<Movimiento>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Usuario>(e =>
        {
            e.Property(u => u.Email).HasMaxLength(256);
            e.Property(u => u.NombreCompleto).HasMaxLength(150);
            e.HasIndex(u => u.Email).IsUnique();
        });

        modelBuilder.Entity<Cuenta>(e =>
        {
            e.Property(c => c.Numero).HasMaxLength(20);
            e.HasIndex(c => c.Numero).IsUnique();
            e.Property(c => c.Moneda).HasMaxLength(3).IsFixedLength();
            e.Property(c => c.Saldo).HasPrecision(18, 2);
            e.Property(c => c.Tipo).HasConversion<string>().HasMaxLength(20);

            e.HasOne(c => c.Usuario)
             .WithMany(u => u.Cuentas)
             .HasForeignKey(c => c.UsuarioId)
             .OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<Movimiento>(e =>
        {
            e.Property(m => m.Monto).HasPrecision(18, 2);
            e.Property(m => m.SaldoPosterior).HasPrecision(18, 2);
            e.Property(m => m.Descripcion).HasMaxLength(200);
            e.Property(m => m.Tipo).HasConversion<string>().HasMaxLength(10);
            e.HasIndex(m => new { m.CuentaId, m.FechaUtc });

            e.HasOne(m => m.Cuenta)
             .WithMany(c => c.Movimientos)
             .HasForeignKey(m => m.CuentaId)
             .OnDelete(DeleteBehavior.Restrict);
        });

        DatosSemilla.Aplicar(modelBuilder);
    }
}
