using System.ComponentModel.DataAnnotations;

namespace MiniBanco.Api.Dtos;

public record LoginRequest(
    [Required, EmailAddress, MaxLength(256)] string Email,
    [Required, MaxLength(128)] string Password);

public record RefreshRequest([Required, MaxLength(200)] string RefreshToken);

public record TokensResponse(
    string AccessToken,
    DateTime AccessTokenExpiraUtc,
    string RefreshToken,
    DateTime RefreshTokenExpiraUtc,
    string NombreCompleto);
