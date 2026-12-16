# Host Manage Listings (Edit, Add Unit, Pause, Delete) — Frontend Flow & Backend API Specification

## 1. Frontend Flow Overview
From **Manage Listings** (`HostListingsScreen`), tapping any property opens **Host Property Preview** (`HostPropertyPreviewScreen`), which displays the full property details and a 2×2 bottom action bar:

1. **Edit**:
   - Skips the initial listing-count & *"You are Listing"* screens.
   - Opens `HostScreen8LocationMap` with `HostUpdatedPropertyDraft` pre-filled from the existing property (including `propertyId`), and continues through Step 1 & Step 2.
   - On final submit, because `propertyId` is non-empty, the frontend will call the **Update Property** endpoint instead of creating a new listing.
2. **Add Unit**:
   - Opens `HostScreen16UnitType` (*"Are you listing this unit for?"* — Stay / Accommodation vs. Event books + unit type selector) with `HostUpdatedPropertyDraft(propertyId: listing.id)`.
   - Continues through the unit details & pricing screens and submits the new unit to the existing `propertyId`.
3. **Pause Listing / Reactivate**:
   - Toggles the property's live status between `listed` and `inactive` (paused).
4. **Delete**:
   - Shows a confirmation dialog and permanently deletes (or archives) the property.

---

## 2. Backend API Requirements

### A. Edit Property (Update Existing Listing)
- **Preferred Endpoint**: `PUT /api/hosts/properties/:id`
- **Auth**: `Authorization: Bearer <JWT_TOKEN>`
- **Path Param**: `:id` — accepts `propertyId` (e.g., `PROP-GOA-101`) or MongoDB `_id`.
- **Request Body**: Same payload structure as `POST /api/hosts/properties` (or partial fields: `title`, `type`, `about`, `address`, `city`, `postalCode`, `country`, `latitude`, `longitude`, `facilities`, `facilityPricing`, `allowsChildren`, `petPolicy`, `checkInTime`, `checkOutTime`, `cancellationPolicy`, `basePrice`, `photos`).
- **Expected Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "message": "Property updated successfully.",
    "property": { "...updated property..." }
  }
  ```
- **Clarification**: When a `listed` property is edited, does its `status` remain `"listed"` or reset to `"pending"` for admin re-verification?

---

### B. Add Unit to Existing Property
- **Endpoint**: `POST /api/hosts/properties/:id/units`
- **Auth**: `Authorization: Bearer <JWT_TOKEN>`
- **Path Param**: `:id` — `propertyId` or MongoDB `_id`.
- **Request Body**: Unit object (for Stay: `unitType`, `roomName`, `bookingAcceptance`, `totalRooms`, `maxGuests`, `beds`, `roomSize`, `roomSizeUnit`, `isSmokingAllowed`, `roomAmenities`, `nightlyRate`, `occupancyPlans`, `photos`; for Event: `eventTypes`, `capacity`, `perEventPrice`, `perPlatePrice`, `bookingAcceptance`).
- **Expected Response (`201 Created` / `200 OK`)**:
  ```json
  {
    "success": true,
    "message": "Unit added successfully.",
    "unit": { "unitId": "UNIT-...", "...": "..." }
  }
  ```

---

### C. Pause Listing / Reactivate
- **Endpoint**: `PATCH /api/hosts/properties/:id/status`
- **Auth**: `Authorization: Bearer <JWT_TOKEN>`
- **Request Body**:
  ```json
  {
    "status": "inactive"
  }
  ```
  *(Valid values: `"inactive"` to pause, `"listed"` to reactivate.)*
- **Expected Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "message": "Listing status updated.",
    "status": "inactive"
  }
  ```

---

### D. Delete Property
- **Endpoint**: `DELETE /api/hosts/properties/:id`
- **Auth**: `Authorization: Bearer <JWT_TOKEN>`
- **Expected Response (`200 OK`)**:
  ```json
  {
    "success": true,
    "message": "Property deleted successfully."
  }
  ```
- **Clarification**: Should `DELETE` fail with `400` if the property has active/upcoming confirmed bookings, or archive/soft-delete it?
