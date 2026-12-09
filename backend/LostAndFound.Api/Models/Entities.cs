using System.ComponentModel.DataAnnotations;

namespace LostAndFound.Api.Models;

/// <summary>Users хүснэгт — бүртгэлтэй хэрэглэгчид</summary>
public class User
{
    public Guid Id { get; set; } = Guid.NewGuid();
    [MaxLength(100)] public string Name { get; set; } = "";

    /// <summary>Нэвтрэх нэр болгон утасны дугаар ашиглана (давхардахгүй)</summary>
    [MaxLength(30)] public string Phone { get; set; } = "";

    /// <summary>Нууц үгийг хэзээ ч ил хадгалахгүй — зөвхөн hash</summary>
    public string PasswordHash { get; set; } = "";
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public List<Item> Items { get; set; } = [];
}

/// <summary>Items хүснэгт — алдсан/олдсон зар</summary>
public class Item
{
    public Guid Id { get; set; } = Guid.NewGuid();

    [MaxLength(150)] public string Title { get; set; } = "";
    [MaxLength(2000)] public string Description { get; set; } = "";

    /// <summary>phone, wallet, keys, bag, documents, electronics, clothing, pet, other</summary>
    [MaxLength(30)] public string Category { get; set; } = "other";

    /// <summary>lost эсвэл found</summary>
    [MaxLength(10)] public string Status { get; set; } = "lost";

    /// <summary>ШУТИС-ийн байр (жишээ: "Хичээлийн 1-р байр")</summary>
    [MaxLength(100)] public string Building { get; set; } = "";

    /// <summary>Давхар / хэсэг (жишээ: "3 давхар")</summary>
    [MaxLength(100)] public string? Area { get; set; }

    /// <summary>Нэмэлт тайлбар (жишээ: "305 тоот, цонхны тавцан дээр")</summary>
    [MaxLength(300)] public string Location { get; set; } = "";
    public DateTime Date { get; set; } = DateTime.UtcNow;

    /// <summary>Шагнал (₮), заавал биш</summary>
    public int? Reward { get; set; }

    [MaxLength(100)] public string ContactName { get; set; } = "";
    [MaxLength(30)] public string ContactPhone { get; set; } = "";

    public bool Resolved { get; set; }
    public int Views { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public Guid UserId { get; set; }
    public User? User { get; set; }

    public List<ItemImage> Images { get; set; } = [];
}

/// <summary>ItemImages хүснэгт — нэг зар олон зурагтай</summary>
public class ItemImage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ItemId { get; set; }
    public Item? Item { get; set; }
    public int SortOrder { get; set; }
    [MaxLength(50)] public string ContentType { get; set; } = "image/jpeg";
    public byte[] Data { get; set; } = [];
}
