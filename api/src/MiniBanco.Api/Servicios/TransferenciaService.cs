using System.Data;
using System.Globalization;
using System.Security.Cryptography;
using System.Text.Json;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using MiniBanco.Api.Data;
using MiniBanco.Api.Dtos;
using MiniBanco.Api.Models;
using MiniBanco.Api.Notificaciones;

namespace MiniBanco.Api.Servicios;

public abstract record ResultadoTransferencia
{
    /// <summary>Json: cuerpo de la respuesta. Repetida: true si vino de la tabla de idempotencia.</summary>
    public sealed record Exito(string Json, bool Repetida) : ResultadoTransferencia;
    public sealed record Error(int CodigoEstado, string Titulo) : ResultadoTransferencia;
}

public class TransferenciaService(
    MiniBancoDbContext db, TimeProvider reloj, ColaNotificaciones notificaciones, ILogger<TransferenciaService> logger)
{
    public const decimal MontoMaximo = 10_000m;

    public async Task<ResultadoTransferencia> EjecutarAsync(
        int usuarioId, string clave, TransferenciaRequest solicitud, CancellationToken ct)
    {
        var hashSolicitud = Convert.ToHexString(SHA256.HashData(JsonSerializer.SerializeToUtf8Bytes(solicitud)));

        // 1) ¿Ya procesamos esta clave? Entonces es un reintento: devolvemos lo mismo, sin tocar saldos.
        var previa = await BuscarPreviaAsync(usuarioId, clave, ct);
        if (previa is not null) return Repetir(previa, hashSolicitud);

        // 2) Reglas de negocio que no requieren la base de datos.
        if (solicitud.Monto <= 0 || solicitud.Monto > MontoMaximo)
            return new ResultadoTransferencia.Error(400, $"El monto debe ser mayor que 0 y como máximo {MontoMaximo:N2}.");
        if (decimal.Round(solicitud.Monto, 2) != solicitud.Monto)
            return new ResultadoTransferencia.Error(400, "El monto admite como máximo 2 decimales.");

        // 3) Todo lo que sigue ocurre en UNA transacción: o pasa todo, o no pasa nada.
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.ReadCommitted, ct);

        var origen = await db.Cuentas.AsNoTracking()
            .SingleOrDefaultAsync(c => c.Id == solicitud.CuentaOrigenId && c.UsuarioId == usuarioId, ct);
        if (origen is null)
            return new ResultadoTransferencia.Error(404, "Cuenta de origen no encontrada."); // 404 y no 403: no revelamos que exista.

        var destino = await db.Cuentas.AsNoTracking()
            .SingleOrDefaultAsync(c => c.Numero == solicitud.NumeroCuentaDestino, ct);
        if (destino is null)
            return new ResultadoTransferencia.Error(404, "La cuenta destino no existe.");
        if (destino.Id == origen.Id)
            return new ResultadoTransferencia.Error(400, "La cuenta destino debe ser distinta de la de origen.");
        if (destino.Moneda != origen.Moneda)
            return new ResultadoTransferencia.Error(422, "Las cuentas tienen monedas distintas.");

        // 4) Actualizamos saldos SIEMPRE en orden de Id: si A->B y B->A ocurren a la vez,
        //    ambas bloquean primero la misma fila y no se produce un interbloqueo (deadlock).
        var monto = solicitud.Monto;
        var fondosSuficientes = true;
        foreach (var cuentaId in new[] { origen.Id, destino.Id }.Order())
        {
            if (cuentaId == origen.Id)
            {
                // UPDATE ... SET Saldo = Saldo - @monto WHERE Id = @id AND Saldo >= @monto
                // La comprobación de fondos y el débito son UNA sola sentencia atómica:
                // dos transferencias simultáneas no pueden dejar el saldo en negativo.
                var filas = await db.Cuentas
                    .Where(c => c.Id == origen.Id && c.Saldo >= monto)
                    .ExecuteUpdateAsync(s => s.SetProperty(c => c.Saldo, c => c.Saldo - monto), ct);
                fondosSuficientes = filas == 1;
                if (!fondosSuficientes) break;
            }
            else
            {
                await db.Cuentas
                    .Where(c => c.Id == destino.Id)
                    .ExecuteUpdateAsync(s => s.SetProperty(c => c.Saldo, c => c.Saldo + monto), ct);
            }
        }

        if (!fondosSuficientes)
        {
            await tx.RollbackAsync(ct);
            return new ResultadoTransferencia.Error(422, "Fondos insuficientes.");
        }

        var saldos = await db.Cuentas.AsNoTracking()
            .Where(c => c.Id == origen.Id || c.Id == destino.Id)
            .ToDictionaryAsync(c => c.Id, c => c.Saldo, ct);

        var ahora = reloj.GetUtcNow().UtcDateTime;
        var referencia = Guid.NewGuid();
        var descripcion = string.IsNullOrWhiteSpace(solicitud.Descripcion) ? null : solicitud.Descripcion.Trim();

        db.Movimientos.AddRange(
            new Movimiento
            {
                CuentaId = origen.Id, FechaUtc = ahora, Tipo = TipoMovimiento.Debito, Monto = monto,
                SaldoPosterior = saldos[origen.Id], Referencia = referencia,
                Descripcion = descripcion ?? $"Transferencia a {Enmascarar(destino.Numero)}"
            },
            new Movimiento
            {
                CuentaId = destino.Id, FechaUtc = ahora, Tipo = TipoMovimiento.Credito, Monto = monto,
                SaldoPosterior = saldos[destino.Id], Referencia = referencia,
                Descripcion = $"Transferencia de {Enmascarar(origen.Numero)}"
            });

        var respuesta = new TransferenciaResponse(
            referencia, origen.Id, destino.Numero, monto, saldos[origen.Id], ahora);
        var json = JsonSerializer.Serialize(respuesta, JsonSerializerOptions.Web);

        // 5) La respuesta se guarda en la MISMA transacción que el dinero.
        db.SolicitudesIdempotentes.Add(new SolicitudIdempotente
        {
            UsuarioId = usuarioId, Clave = clave, HashSolicitud = hashSolicitud,
            CodigoEstado = StatusCodes.Status201Created, CuerpoRespuesta = json, CreadoUtc = ahora
        });

        try
        {
            await db.SaveChangesAsync(ct);
            await tx.CommitAsync(ct);
        }
        catch (DbUpdateException ex) when (EsClaveDuplicada(ex))
        {
            // Carrera: otra petición con la misma clave terminó primero. Deshacemos nuestro
            // débito y devolvemos la respuesta que ella guardó.
            await tx.RollbackAsync(ct);
            db.ChangeTracker.Clear();
            logger.LogInformation("Transferencia duplicada concurrente con clave {Clave}", clave);
            previa = await BuscarPreviaAsync(usuarioId, clave, ct);
            return Repetir(previa!, hashSolicitud);
        }

        logger.LogInformation("Transferencia {Referencia} de {Origen} a {Destino} por {Monto}",
            referencia, origen.Id, destino.Id, monto);

        // 6) Notificaciones DESPUÉS del commit: nunca avisamos de algo que pudo deshacerse.
        //    Un reintento con la misma clave (paso 1) no llega aquí, así que no se avisa dos veces.
        AvisarTransferencia(usuarioId, origen, destino, monto, referencia);
        return new ResultadoTransferencia.Exito(json, Repetida: false);
    }

    private void AvisarTransferencia(int usuarioId, Cuenta origen, Cuenta destino, decimal monto, Guid referencia)
    {
        var importe = $"{origen.Moneda} {monto.ToString("N2", CultureInfo.InvariantCulture)}";
        var datos = new Dictionary<string, string> { ["tipo"] = "transferencia", ["referencia"] = referencia.ToString() };

        notificaciones.Encolar(usuarioId, new NotificacionPush(
            "Transferencia enviada", $"Enviaste {importe} a la cuenta {Enmascarar(destino.Numero)}.", datos));

        if (destino.UsuarioId != usuarioId)
        {
            notificaciones.Encolar(destino.UsuarioId, new NotificacionPush(
                "Recibiste una transferencia", $"Recibiste {importe} de la cuenta {Enmascarar(origen.Numero)}.", datos));
        }
    }

    private Task<SolicitudIdempotente?> BuscarPreviaAsync(int usuarioId, string clave, CancellationToken ct) =>
        db.SolicitudesIdempotentes.AsNoTracking()
            .SingleOrDefaultAsync(s => s.UsuarioId == usuarioId && s.Clave == clave, ct);

    private static ResultadoTransferencia Repetir(SolicitudIdempotente previa, string hashSolicitud) =>
        previa.HashSolicitud == hashSolicitud
            ? new ResultadoTransferencia.Exito(previa.CuerpoRespuesta, Repetida: true)
            : new ResultadoTransferencia.Error(422, "La clave de idempotencia ya se usó con datos distintos.");

    // 2601/2627: violación de índice único / clave primaria en SQL Server.
    private static bool EsClaveDuplicada(DbUpdateException ex) =>
        ex.InnerException is SqlException { Number: 2601 or 2627 };

    public static string Enmascarar(string numero) => $"****{numero[^4..]}";
}
