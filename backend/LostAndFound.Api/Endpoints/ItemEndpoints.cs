using System.Security.Claims;
using LostAndFound.Api.Data;
using LostAndFound.Api.Models;
using Microsoft.EntityFrameworkCore;

namespace LostAndFound.Api.Endpoints;

public static class ItemEndpoints
{
    private const int MaxImages = 6;
    private const int MaxImageBytes = 3 * 1024 * 1024; // 3MB

    public static void MapItemEndpoints(this WebApplication app)
    {
        var items = app.MapGroup("/api/items");

        // Жагсаалт: GET /api/items?status=lost&category=phone&building=Номын сан&area=2 давхар&q=iphone
        items.MapGet("/", async (AppDbContext db, string? status, string? category,
            string? building, string? area, string? q) =>
        {
            var query = db.Items.AsNoTracking();
            if (!string.IsNullOrWhiteSpace(building)) query = query.Where(i => i.Building == building);
            if (!string.IsNullOrWhiteSpace(area)) query = query.Where(i => i.Area == area);
            if (!string.IsNullOrWhiteSpace(status)) query = query.Where(i => i.Status == status);
            if (!string.IsNullOrWhiteSpace(category)) query = query.Where(i => i.Category == category);
            if (!string.IsNullOrWhiteSpace(q))
                query = query.Where(i =>
                    i.Title.Contains(q) || i.Description.Contains(q) || i.Location.Contains(q));

            return await Project(query.OrderByDescending(i => i.CreatedAt)).ToListAsync();
        });

        // Миний зарууд
        items.MapGet("/mine", async (AppDbContext db, ClaimsPrincipal user) =>
        {
            var uid = user.UserId();
            var query = db.Items.AsNoTracking()
                .Where(i => i.UserId == uid)
                .OrderByDescending(i => i.CreatedAt);
            return await Project(query).ToListAsync();
        }).RequireAuthorization();

        // Нэг зар (үзсэн тоог нэмнэ)
        items.MapGet("/{id:guid}", async (AppDbContext db, Guid id) =>
        {
            await db.Items.Where(i => i.Id == id)
                .ExecuteUpdateAsync(s => s.SetProperty(i => i.Views, i => i.Views + 1));
            var item = await Project(db.Items.AsNoTracking().Where(i => i.Id == id))
                .FirstOrDefaultAsync();
            return item is null ? Results.NotFound() : Results.Ok(item);
        });

        // Шинэ зар — нэвтэрсэн байх шаардлагатай
        items.MapPost("/", async (AppDbContext db, ClaimsPrincipal user, CreateItemDto dto) =>
        {
            if (dto.Status is not ("lost" or "found"))
                return Results.BadRequest(new { message = "status нь lost эсвэл found байна" });
            if (dto.Images is { Count: > MaxImages })
                return Results.BadRequest(new { message = $"Хамгийн ихдээ {MaxImages} зураг" });

            var item = new Item
            {
                UserId = user.UserId()!.Value,
                Title = dto.Title.Trim(),
                Description = dto.Description.Trim(),
                Category = dto.Category,
                Status = dto.Status,
                Building = dto.Building.Trim(),
                Area = string.IsNullOrWhiteSpace(dto.Area) ? null : dto.Area.Trim(),
                Location = dto.Location?.Trim() ?? "",
                Date = dto.Date,
                Reward = dto.Reward is > 0 ? dto.Reward : null,
                ContactName = dto.ContactName.Trim(),
                ContactPhone = dto.ContactPhone.Trim(),
            };

            var order = 0;
            foreach (var b64 in dto.Images ?? new List<string>())
            {
                byte[] data;
                try { data = Convert.FromBase64String(b64); }
                catch (FormatException) { return Results.BadRequest(new { message = "Зураг буруу форматтай" }); }
                if (data.Length > MaxImageBytes)
                    return Results.BadRequest(new { message = "Зураг 3MB-аас их байна" });
                item.Images.Add(new ItemImage { Data = data, SortOrder = order++ });
            }

            db.Items.Add(item);
            await db.SaveChangesAsync();

            var created = await Project(db.Items.AsNoTracking().Where(i => i.Id == item.Id)).FirstAsync();
            return Results.Created($"/api/items/{item.Id}", created);
        }).RequireAuthorization();

        // "Эзэндээ очсон" төлөв сэлгэх — зөвхөн зарын эзэн
        items.MapPatch("/{id:guid}/resolved", async (AppDbContext db, ClaimsPrincipal user, Guid id) =>
        {
            var item = await db.Items.FindAsync(id);
            if (item is null) return Results.NotFound();
            if (item.UserId != user.UserId()) return Results.Forbid();

            item.Resolved = !item.Resolved;
            await db.SaveChangesAsync();
            return Results.Ok(await Project(db.Items.AsNoTracking().Where(i => i.Id == id)).FirstAsync());
        }).RequireAuthorization();

        // Устгах — зөвхөн зарын эзэн
        items.MapDelete("/{id:guid}", async (AppDbContext db, ClaimsPrincipal user, Guid id) =>
        {
            var item = await db.Items.FindAsync(id);
            if (item is null) return Results.NotFound();
            if (item.UserId != user.UserId()) return Results.Forbid();

            db.Items.Remove(item);
            await db.SaveChangesAsync();
            return Results.NoContent();
        }).RequireAuthorization();

        // Зураг: GET /api/images/{id}  → апп Image.network-оор уншина
        app.MapGet("/api/images/{id:guid}", async (AppDbContext db, Guid id) =>
        {
            var img = await db.ItemImages.AsNoTracking()
                .Where(i => i.Id == id)
                .Select(i => new { i.Data, i.ContentType })
                .FirstOrDefaultAsync();
            return img is null ? Results.NotFound() : Results.File(img.Data, img.ContentType);
        });
    }

    /// <summary>Database-ийн мөрийг апп руу илгээх хэлбэрт хөрвүүлнэ (зургийн bytes-гүйгээр)</summary>
    private static IQueryable<ItemDto> Project(IQueryable<Item> q) => q.Select(i => new ItemDto(
        i.Id, i.Title, i.Description, i.Category, i.Status, i.Building, i.Area, i.Location, i.Date, i.Reward,
        i.ContactName, i.ContactPhone, i.Resolved, i.Views, i.CreatedAt,
        new OwnerDto(i.User!.Id, i.User.Name),
        i.Images.OrderBy(img => img.SortOrder).Select(img => img.Id).ToList()));
}
