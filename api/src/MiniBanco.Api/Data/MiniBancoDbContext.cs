using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Models;

namespace MiniBanco.Api.Data;

public class MiniBancoDbContext(DbContextOptions<MiniBancoDbContext> options) : DbContext(options)
{
    public DbSet<Usuario> Usuarios => Set<Usuario>();
    public DbSet<Cuenta> Cuentas => Set<Cuenta>();
    public DbSet<Movimiento> Movimientos => Set<Movimiento>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Usuario>(e =>
        {
            e.Property(u => u.Email).HasMaxLength(256);
            e.Property(u => u.NombreCompleto).HasMaxLength(150);
            e.Property(u => u.PasswordHash).HasMaxLength(200);
            e.HasIndex(u => u.Email).IsUnique();
        });

        modelBuilder.Entity<RefreshToken>(e =>
        {
            e.Property(t => t.TokenHash).HasMaxLength(64).IsFixedLength();
            e.HasIndex(t => t.TokenHash).IsUnique();
            e.HasIndex(t => t.FamiliaId);
            e.Property(t => t.Motivo).HasMaxLength(20);

            // Token de concurrencia: el UPDATE incluye "WHERE RevocadoUtc IS NULL".
            // Si dos peticiones intentan rotar el mismo token a la vez, solo una gana.
            e.Property(t => t.RevocadoUtc).IsConcurrencyToken();

            e.HasOne(t => t.Usuario)
             .WithMany()
             .HasForeignKey(t => t.UsuarioId)
             .OnDelete(DeleteBehavior.Cascade);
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
