# Customer Dashboard API — Backend Clarification Questions

Below are the questions for the Customer Dashboard APIs (`GET /api/customer/dashboard`, `GET /api/customer/dashboard/section/:section`, `POST/GET/DELETE /api/customer/recent-searches`, `GET/POST /api/properties/wishlist`) so we can integrate them with zero assumptions.

---

## 1. `GET /api/customer/dashboard`
1. **Sample `200 OK` JSON**: Could you share a sample JSON response for `GET /api/customer/dashboard` showing the exact field names inside:
   - `header` (e.g. `userName`, `location`, `unreadNotifications`?)
   - `services[]` (e.g. `id`, `title`, `icon`, `isEnabled`?)
   - `banners[]` (`bannerId`, `title`, `subtitle`, `badgeText`, `image`, `placement`, `targetScreen`, `targetParams`)
   - `recentSearches[]`
   - `recentCities[]` (e.g. `city`, `state`, `image`, `propertyCount`?)
   - `hotels[]`, `resorts[]`, `farmStays[]` (exact card fields: `propertyId`, `title`, `image`, `rating`, `reviewsCount`, `basePrice`, `priceDisplayText`, `distanceText`, `isWishlisted`, `shareData`?)
   - `banquetHalls[]` (exact dual-pricing fields for `per_event` and `per_plate`)
   - `heritagePlaces[]` (exact fields: `heritageId`/`_id`, `title`, `image`, `city`, `rating`, `distanceText`, etc.)
   - `reviews[]` (exact fields: `reviewerName`, `reviewerCity`, `rating`, `comment`, `targetTitle`, `targetImage`, `createdAt`?)

---

## 2. `GET /api/customer/dashboard/section/:section`
1. **Response Shape**: What are the exact response keys for paginated sections? (e.g., `{ success, section, page, limit, total, totalPages, hasMore, items: [...] }`?)

---

## 3. `POST /api/customer/recent-searches` & `GET /api/customer/recent-searches`
1. **Authentication**: Does `POST /api/customer/recent-searches` and `GET /api/customer/recent-searches` work with `optionalAuth` (or require JWT)?
2. **Response Shape**: What fields are inside each item of `GET /api/customer/recent-searches`?

---

## 4. `shareData` & Wishlist
1. **`shareData`**: What exact fields are inside `shareData` on property/banquet/heritage cards (e.g. `title`, `text`, `url`)?
2. **`GET /api/properties/wishlist`**: Does `allItems[]` have a unified `itemType` field (`"property"` | `"banquet_hall"` | `"heritage"` | `"city"`) so the Wishlist screen can render all types in one list?
