# Backend Issue: Event Halls Search Returning Empty (`GET /api/properties/events/search`)

## Symptom
Searching for Event Halls in **Hyderabad** returns `"total": 0, "halls": []` even though active/listed Function Hall properties exist in Hyderabad (e.g. `richhmind x function hall` in `Hyderabad, India`).

### Reproduction
```
GET /api/properties/events/search?city=Hyderabad&guests=300&page=1&limit=20
```
**Actual Response:**
```json
{
  "success": true,
  "view": "list",
  "total": 0,
  "page": 1,
  "limit": 20,
  "searchSummary": {
    "city": "Hyderabad",
    "date": null,
    "eventType": "All Events",
    "guests": 300
  },
  "halls": []
}
```

---

## Root Cause (`src/controllers/eventProperty.controller.js`)
1. **Strict `status` filter (`EVENT_PROPERTY_FILTER`, lines 21–28):**
   ```js
   const EVENT_PROPERTY_FILTER = {
     status: { $in: ["listed", "featured"] },
     ...
   };
   ```
   Properties with `status: "active"` (or other active/published statuses) are excluded.
2. **Single-field `city` filter (`searchEventHalls`, lines 88–90):**
   ```js
   if (city) {
     query.city = new RegExp(city, "i");
   }
   ```
   If `"Hyderabad"` is stored in `location` or `address` rather than `city`, the property will not match.

---

## Suggested Fix
1. Include `"active"` in `EVENT_PROPERTY_FILTER.status` (e.g. `status: { $in: ["listed", "featured", "active"] }`).
2. Match `city` across `city`, `location`, and `address` (or ensure `city` is consistently populated when saving/publishing Event properties).
