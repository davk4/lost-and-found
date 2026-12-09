using System.ComponentModel.DataAnnotations;

namespace LostAndFound.Api.Models;

// ---------- Auth ----------
public record RegisterDto(
    [Required, MaxLength(100)] string Name,
    [Required, MaxLength(30)] string Phone,
    [Required, MinLength(6)] string Password);

public record LoginDto([Required] string Phone, [Required] string Password);

public record UserDto(Guid Id, string Name, string Phone, DateTime CreatedAt);

public record AuthResponse(string Token, UserDto User);

// ---------- Items ----------
public record CreateItemDto(
    [Required, MaxLength(150)] string Title,
    [Required, MaxLength(2000)] string Description,
    [Required] string Category,
    [Required] string Status,
    [Required, MaxLength(100)] string Building,
    [MaxLength(100)] string? Area,
    [MaxLength(300)] string? Location,
    DateTime Date,
    int? Reward,
    [Required, MaxLength(100)] string ContactName,
    [Required, MaxLength(30)] string ContactPhone,
    // base64 зургууд (хамгийн ихдээ 6)
    List<string>? Images);

public record OwnerDto(Guid Id, string Name);

public record ItemDto(
    Guid Id,
    string Title,
    string Description,
    string Category,
    string Status,
    string Building,
    string? Area,
    string Location,
    DateTime Date,
    int? Reward,
    string ContactName,
    string ContactPhone,
    bool Resolved,
    int Views,
    DateTime CreatedAt,
    OwnerDto Owner,
    List<Guid> ImageIds);
