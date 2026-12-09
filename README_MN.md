# ШУТИС Lost & Found — Flutter + ASP.NET Core + SQL Server

Сургууль доторх алдсан, олдсон эд зүйлсийн зарын апп.

## Боломжууд
- **Нэвтрэх / Бүртгүүлэх** (утас + нууц үг). Хэрэглэгч SQL Server-ийн `Users` хүснэгтэд, нууц үг hash-лагдаж хадгалагдана. Token утсан дээр хадгалагдаж, дахин нээхэд нэвтэрсэн хэвээр.
- Зарын сайт маягийн **grid нүүр**: зураг, шагнал, байршил, хугацаа
- Хайлт, **ангиллын дугуй icon-ууд**, Алдсан/Олдсон шүүлтүүр
- **Байршлын шүүлтүүр**: ШУТИС-ийн байр → давхар (`lib/data/campus_locations.dart`-д засна)
- Зар нэмэх: **6 хүртэл зураг**, ангилал, байр/давхар, өрөө, огноо, шагнал, холбоо барих
- Дэлгэрэнгүй: зургийн галерей (гүйлгэх, томруулах), үзсэн тоо, **залгах** товч
- Профайл: миний зарууд, статистик, "эзэндээ очсон" тэмдэглэх, устгах (зөвхөн эзэн)
- Light / Dark горим

## Бүтэц
```
lost_and_found/
  pubspec.yaml
  lib/
    main.dart
    theme.dart
    models/      item.dart, app_user.dart
    data/        item_store.dart, auth_store.dart, campus_locations.dart
    services/    api_service.dart        ← серверийн хаяг энд
    screens/     main_shell, home, detail, add_item, login, profile
    widgets/     item_card, status_badge, location_picker, empty_state
    utils/       format.dart
  backend/
    LostAndFound.Api/                    ← ASP.NET Core 8 Web API
      Program.cs, appsettings.json
      Models/ Entities.cs, Dtos.cs
      Data/ AppDbContext.cs
      Endpoints/ AuthEndpoints.cs, ItemEndpoints.cs
    sql/create_database.sql              ← хүснэгтийн бүтэц (лавлах)
```

## Database: Users, Items, ItemImages
| Хүснэгт | Агуулга |
|---|---|
| Users | Id, Name, Phone (давхардахгүй), PasswordHash, CreatedAt |
| Items | Id, Title, Description, Category, Status, Building, Area, Location, Date, Reward, ContactName, ContactPhone, Resolved, Views, CreatedAt, UserId |
| ItemImages | Id, ItemId, SortOrder, ContentType, Data (VARBINARY) |

## Ажиллуулах

### 1. SQL Server
- SQL Server (Express хангалттай) + SSMS суулгасан байх.
- `backend/LostAndFound.Api/appsettings.json` дахь connection string:
  - Энгийн: `Server=localhost;...`
  - **SQL Express** бол: `Server=localhost\\SQLEXPRESS;...`
  - sa нэвтрэлттэй бол: `Server=localhost;Database=LostAndFoundDb;User Id=sa;Password=...;TrustServerCertificate=True`
- `Jwt:Key`-г өөрийн урт (32+ тэмдэгт) нууц үгээр соль.
- Database, хүснэгтүүд API анх асахад **автоматаар** үүснэ.

### 2. API асаах (.NET 10 SDK)
JWT нууц түлхүүрийг GitHub-д хадгалдаггүй. Анх удаа өөрийн 32+ тэмдэгттэй
түлхүүрийг user-secrets-д хадгална (appsettings.json доторх `CHANGE-ME...` утгыг
ашиглах ёсгүй):
```
cd backend/LostAndFound.Api
dotnet user-secrets set "Jwt:Key" "ЭНД-32-ООС-ДЭЭШ-ТЭМДЭГТТЭЙ-НУУЦ-ТҮЛХҮҮР"
dotnet run
```
`dotnet run` нь Properties/launchSettings.json-оор Development горимд асдаг тул
user-secrets автоматаар уншигдана.
http://localhost:5000/swagger — API-г турших.

### 3. Flutter апп
```
flutter pub get
flutter run
```
- Windows / Chrome: `http://localhost:5000`
- Android эмулятор: автоматаар `http://10.0.2.2:5000`
- Жинхэнэ утас: `lib/services/api_service.dart`-д компьютерийн IP (`ipconfig`) тавина, firewall-д 5000 портыг нээнэ.

**Android:** `android/app/src/main/AndroidManifest.xml`
- `<manifest>` дотор: `<uses-permission android:name="android.permission.INTERNET"/>`
- `<application` tag-д: `android:usesCleartextTraffic="true"`

**iOS:** `ios/Runner/Info.plist`-д `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` нэмнэ.

## API
| Method | URL | Нэвтрэх | Үйлдэл |
|---|---|---|---|
| POST | `/api/auth/register` | | Бүртгүүлэх |
| POST | `/api/auth/login` | | Нэвтрэх → token |
| GET | `/api/auth/me` | ✔ | Одоогийн хэрэглэгч |
| GET | `/api/items?status=&category=&building=&area=&q=` | | Жагсаалт |
| GET | `/api/items/mine` | ✔ | Миний зарууд |
| GET | `/api/items/{id}` | | Дэлгэрэнгүй (+үзсэн тоо) |
| POST | `/api/items` | ✔ | Зар нэмэх (base64 зургууд) |
| PATCH | `/api/items/{id}/resolved` | ✔ эзэн | Эзэндээ очсон сэлгэх |
| DELETE | `/api/items/{id}` | ✔ эзэн | Устгах |
| GET | `/api/images/{id}` | | Зураг |
