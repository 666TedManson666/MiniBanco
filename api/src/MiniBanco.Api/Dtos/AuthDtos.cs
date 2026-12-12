using System.ComponentModel.DataAnnotations;

namespace MiniBanco.Api.Dtos;

public record LoginRequest(
    [Required, EmailAddress, MaxLength(256)] string Email,
    [Required, MaxLength(128)] string Password);

public record RefreshRequest([Required, MaxLength(200)] string RefreshToken);

/// <summary>FidDispositivo (opcional): ese teléfono deja de recibir notificaciones push.</summary>
public record LogoutRequest(
    [Required, MaxLength(200)] string RefreshToken,
    [MaxLength(200)] string? FidDispositivo = null);

public record TokensResponse(
    string AccessToken,
    DateTime AccessTokenExpiraUtc,
    string RefreshToken,
    DateTime RefreshTokenExpiraUtc,
    string NombreCompleto);
