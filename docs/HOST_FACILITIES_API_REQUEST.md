# Host Property Facilities — Backend API Request

## Requirement
On the Host Onboarding / Property Setup screen (*"What facilities and services can guests use at your property?"*), the list of facilities is currently hardcoded in the Flutter app. We need these facilities to be **fetched dynamically from the backend** so new facilities can be added/updated without an app release.

---

## Requested Endpoint

### `GET /api/hosts/properties/facilities`
*(Alternatively, if already part of `GET /api/hosts/properties/metadata`, please confirm the exact key and structure.)*

- **Auth**: `Authorization: Bearer <JWT_TOKEN>` (or public/optionalAuth)
- **Optional Query Params**:
  - `listingPurpose` (`"stay"` | `"event"` | `"all"`) — if facilities differ between Stay properties and Event/Banquet Halls.

### Expected Response (`200 OK`)
```json
{
  "success": true,
  "facilities": [
    {
      "id": "restaurant",
      "label": "Restaurant",
      "category": "stay"
    },
    {
      "id": "wifi",
      "label": "WiFi",
      "category": "all"
    },
    {
      "id": "swimming_pool",
      "label": "Swimming Pool",
      "category": "stay"
    },
    {
      "id": "sound_system",
      "label": "Sound System",
      "category": "event"
    }
  ]
}
```

---

## Clarification Questions
1. Is there already a `facilities` list in `GET /api/hosts/properties/metadata`, or should we use a dedicated `GET /api/hosts/properties/facilities` endpoint?
2. When submitting the property (`POST /api/hosts/properties` / `PUT /api/hosts/properties/:id`), should the frontend send an array of facility **labels** (e.g. `["WiFi", "Swimming Pool"]`) or facility **IDs** (e.g. `["wifi", "swimming_pool"]`)?
3. Should `"Other"` (custom facility input) be handled as a special option or just a standard item?
