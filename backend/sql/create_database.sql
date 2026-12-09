-- Lost & Found database (SSMS дээр гараар үүсгэх бол)
-- Тэмдэглэл: API анх асахдаа эдгээр хүснэгтийг автоматаар үүсгэдэг тул
-- энэ script-ийг ажиллуулах заавал биш. Хүснэгтийн бүтцийг харахад хэрэгтэй.

IF DB_ID('LostAndFoundDb') IS NULL
    CREATE DATABASE LostAndFoundDb;
GO
USE LostAndFoundDb;
GO

CREATE TABLE dbo.Users (
    Id           UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
    Name         NVARCHAR(100)    NOT NULL,
    Phone        NVARCHAR(30)     NOT NULL UNIQUE,   -- нэвтрэх нэр
    PasswordHash NVARCHAR(MAX)    NOT NULL,          -- нууц үгийн hash (ил биш)
    CreatedAt    DATETIME2        NOT NULL
);

CREATE TABLE dbo.Items (
    Id           UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
    Title        NVARCHAR(150)    NOT NULL,
    Description  NVARCHAR(2000)   NOT NULL,
    Category     NVARCHAR(30)     NOT NULL,
    Status       NVARCHAR(10)     NOT NULL,          -- 'lost' / 'found'
    Building     NVARCHAR(100)    NOT NULL,          -- ШУТИС-ийн байр
    Area         NVARCHAR(100)    NULL,              -- давхар / хэсэг
    Location     NVARCHAR(300)    NOT NULL,          -- нэмэлт тайлбар (өрөө г.м.)
    Date         DATETIME2        NOT NULL,
    Reward       INT              NULL,              -- шагнал ₮
    ContactName  NVARCHAR(100)    NOT NULL,
    ContactPhone NVARCHAR(30)     NOT NULL,
    Resolved     BIT              NOT NULL,
    Views        INT              NOT NULL,
    CreatedAt    DATETIME2        NOT NULL,
    UserId       UNIQUEIDENTIFIER NOT NULL
        REFERENCES dbo.Users(Id) ON DELETE CASCADE
);
CREATE INDEX IX_Items_Status    ON dbo.Items(Status);
CREATE INDEX IX_Items_CreatedAt ON dbo.Items(CreatedAt);
CREATE INDEX IX_Items_Building  ON dbo.Items(Building);

CREATE TABLE dbo.ItemImages (
    Id          UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
    ItemId      UNIQUEIDENTIFIER NOT NULL
        REFERENCES dbo.Items(Id) ON DELETE CASCADE,
    SortOrder   INT              NOT NULL,
    ContentType NVARCHAR(50)     NOT NULL,
    Data        VARBINARY(MAX)   NOT NULL             -- зургийн өгөгдөл
);
GO

-- Хэрэгтэй query-ууд:
-- SELECT Name, Phone, CreatedAt FROM Users;
-- SELECT i.Title, i.Status, u.Name AS Owner, (SELECT COUNT(*) FROM ItemImages x WHERE x.ItemId = i.Id) AS Zurag
--   FROM Items i JOIN Users u ON u.Id = i.UserId ORDER BY i.CreatedAt DESC;
