# Customer Dashboard Screen — Backend API Specification

## Important Clarification
Earlier, the dashboard API returned user booking history / past bookings. **That is NOT what the Customer Dashboard screen needs.**  
The Customer Dashboard is a **discovery & recommendation** screen. It needs **recommended / featured** listings across each category, plus **customer reviews**, so any customer (including new or guest users) sees rich discovery content.

If any subsection array is empty (`[]`), the Flutter UI will completely hide that subsection.

---

## Endpoint
`GET /api/customer/dashboard`
- **Auth**: `optionalAuth` (`Authorization: Bearer <JWT_TOKEN>` optional)
- **Query Params**: `lat` (optional), `lng` (optional), `limit` (optional, default `6`)

---

## Required Response Sections & Card Fields

### 1. `hotels[]` — Recommended Hotels
Each item:
- `propertyId` (String, e.g. `"PROP-HYD-101"`)
- `title` (String)
- `image` (String, full URL)
- `location` / `city` (String)
- `basePrice` (Number) & `priceDisplayText` (String, e.g. `"₹4,000 / Night"`)
- `rating` (Number) & `reviewsCount` (Number)
- `distanceText` (String, e.g. `"5 KM away"`)
- `isWishlisted` (Boolean)

### 2. `resorts[]` — Recommended Resorts
- Same card schema as `hotels[]`.

### 3. `banquetHalls[]` — Recommended Banquet Halls
- Same card schema as `hotels[]`, plus:
  - `perEventPrice` (Number, optional)
  - `perPlatePrice` (Number, optional)
  - `capacity` (Number, optional)

### 4. `farmStays[]` — Recommended Farm Stays
- Same card schema as `hotels[]`.

### 5. `heritagePlaces[]` — Recommended Heritage & Historic Places
Each item:
- `heritageId` (String)
- `title` (String, e.g. `"Golconda Fort"`)
- `image` (String, full URL)
- `location` / `city` (String)
- `rating` (Number) & `reviewsCount` (Number)
- `distanceText` (String)
- `isWishlisted` (Boolean)

### 6. `reviews[]` — Customer Reviews
Public reviews given by customers on properties/stays/banquets/heritage:
- `reviewId` (String)
- `reviewerName` (String, e.g. `"Mr. Kumar"`)
- `reviewerCity` (String, e.g. `"Hyderabad"`)
- `rating` (Number, e.g. `4.2`)
- `comment` (String)
- `targetId` (String, e.g. `propertyId`)
- `targetTitle` (String, e.g. `"Sri Sai Hotel & Resorts"`)
- `targetImage` (String, full URL)
- `targetLocation` (String)
- `createdAt` (ISO-8601 String)

### 7. Optional Discovery Sections
- `recentSearches[]` (if the user has recent searches; otherwise `[]`)
- `recentCities[]` (`city`, `state`, `image`)

---

## Pagination ("View All →")
`GET /api/customer/dashboard/section/:section?page=1&limit=20&lat=...&lng=...`
- Supported `:section` values: `hotels`, `resorts`, `banquet-halls`, `farm-stays`, `heritage`, `reviews`, `recent-searches`, `recent-cities`.
- Returns `{ success: true, section, page, limit, total, hasMore, items: [...] }`.
