# Backend Request: Distinct Room Type / Unit Name in Units API

## Issue
In `GET /api/hosts/properties/:propertyId/units` (under `milestones.step2.units[]`), all Stay units currently return the same `unitName` and `roomName` (`"Double room"`), and `unitType` is omitted:

```json
{
  "unitId": "UNIT-RM-055495",
  "listingPurpose": "stay",
  "unitName": "Double room",
  "roomName": "Double room",
  "price": 2000
}
```

Because `unitType` is missing and `unitName` / `roomName` are identical across different room types, the **Book Offline** room type dropdown cannot distinguish between the host's registered room types (e.g. Standard, Deluxe, Suite, etc.).

---

## Required Changes (`Zaatra_Backend-main`)
1. Include `unitType` (and/or `roomType`) on each item in `milestones.step2.units[]` in `GET /api/hosts/properties/:propertyId/units` (and in `GET /api/hosts/properties`).
2. Ensure the saved `unitName` / `roomName` / `unitType` reflects the actual room type selected by the host during unit creation/registration (instead of defaulting all units to `"Double room"`).
