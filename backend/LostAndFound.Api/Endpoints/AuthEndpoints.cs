using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using LostAndFound.Api.Data;
using LostAndFound.Api.Models;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;

namespace LostAndFound.Api.Endpoints;

public static class AuthEndpoints
{
    private static readonly PasswordHasher<User> Hasher = new();

    public static void MapAuthEndpoints(this WebApplication app)
    {
        var auth = app.MapGroup("/api/auth");

        // Бүртгүүлэх
        auth.MapPost("/register", async (AppDbContext db, IConfiguration cfg, RegisterDto dto) =>
        {
            var phone = NormalizePhone(dto.Phone);
            if (phone.Length < 8)
                return Results.BadRequest(new { message = "Утасны дугаар буруу байна" });
            if (dto.Password.Length < 6)
                return Results.BadRequest(new { message = "Нууц үг хамгийн багадаа 6 тэмдэгт" });
            if (await db.Users.AnyAsync(u => u.Phone == phone))
                return Results.Conflict(new { message = "Энэ дугаараар бүртгэл үүссэн байна" });

            var user = new User { Name = dto.Name.Trim(), Phone = phone };
            user.PasswordHash = Hasher.HashPassword(user, dto.Password);
            db.Users.Add(user);
            await db.SaveChangesAsync();

            return Results.Ok(new AuthResponse(CreateToken(user, cfg), ToDto(user)));
        });

        // Нэвтрэх
        auth.MapPost("/login", async (AppDbContext db, IConfiguration cfg, LoginDto dto) =>
        {
            var phone = NormalizePhone(dto.Phone);
            var user = await db.Users.FirstOrDefaultAsync(u => u.Phone == phone);
            if (user is null ||
                Hasher.VerifyHashedPassword(user, user.PasswordHash, dto.Password) == PasswordVerificationResult.Failed)
            {
                return Results.BadRequest(new { message = "Утас эсвэл нууц үг буруу байна" });
            }
            return Results.Ok(new AuthResponse(CreateToken(user, cfg), ToDto(user)));
        });

        // Одоо нэвтэрсэн хэрэглэгч
        auth.MapGet("/me", async (AppDbContext db, ClaimsPrincipal principal) =>
        {
            var id = principal.UserId();
            var user = id is null ? null : await db.Users.FindAsync(id.Value);
            return user is null ? Results.Unauthorized() : Results.Ok(ToDto(user));
        }).RequireAuthorization();
    }

    public static Guid? UserId(this ClaimsPrincipal p) =>
        Guid.TryParse(p.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;

    private static string NormalizePhone(string phone) =>
        new(phone.Where(char.IsDigit).ToArray());

    private static UserDto ToDto(User u) => new(u.Id, u.Name, u.Phone, u.CreatedAt);

    private static string CreateToken(User user, IConfiguration cfg)
    {
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(cfg["Jwt:Key"]!));
        var token = new JwtSecurityToken(
            issuer: cfg["Jwt:Issuer"],
            audience: cfg["Jwt:Issuer"],
            claims:
            [
                new Claim(ClaimTypes.NameIdentifier, user.Id.ToString()),
                new Claim(ClaimTypes.Name, user.Name),
            ],
            expires: DateTime.UtcNow.AddDays(30),
            signingCredentials: new SigningCredentials(key, SecurityAlgorithms.HmacSha256));
        return new JwtSecurityTokenHandler().WriteToken(token);
    }
}
