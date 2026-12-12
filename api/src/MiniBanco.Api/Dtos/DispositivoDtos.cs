using System.ComponentModel.DataAnnotations;

namespace MiniBanco.Api.Dtos;

/// <summary>Fid: Firebase Installation ID que la app obtiene de FirebaseMessaging.onRegistered.</summary>
public record RegistrarDispositivoRequest([Required, MaxLength(200)] string Fid);
