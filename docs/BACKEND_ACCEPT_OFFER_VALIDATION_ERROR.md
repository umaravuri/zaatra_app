# Backend Error: `POST /api/customer/messages/:id/accept` Mongoose Validation Failed

When the customer taps **Accept & Continue** on a Host Counter-Offer, `POST /api/customer/messages/:id/accept` fails with:

```
Booking validation failed:
- city: Path `city` is required.
- negotiationStatus: `accepted` is not a valid enum value for path `negotiationStatus`.
```

## Fix Needed in `Zaatra_Backend-main` (`finalizeAcceptedOfferBooking` / `Booking.model.js`)
1. **`city`:** Populate `city` on the created `Booking` from `property.city` (or `details.city` / fallback).
2. **`negotiationStatus`:** Either use a valid enum value from `Booking.model.js` (e.g. `"none"` / `"host_countered"` / `"completed"` / `"agreed"`) or add `"accepted"` to the `negotiationStatus` enum in `Booking.model.js`.
