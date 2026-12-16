# Backend Request: Booking Details in Host Availability Date Slots (`GET /api/hosts/availability`)

## Current Behavior (`Zaatra_Backend-main`)
In `src/services/calendarResolver.service.js` (`resolveMonthlyCalendar`, lines 252–304), each booked slot in `calendar[].slots[]` only returns:
- `bookingId`
- `customerName`
- `timeWindow`
- `status` (`"zaatra_booked"` or `"direct_booked"`)

It does **not** include the `booking` details object, so `HostDateDetailScreen` only shows `"ZAATRA Booked"` / `"Offline booked"` without the booking summary shown in the design.

---

## Required Changes
For every booked slot (`"zaatra_booked"` and `"direct_booked"` / offline) in `calendarResolver.service.js`:
Include a `booking` object on the slot (and/or in `calendar[].bookings[]`) with:

### Event Bookings
```json
"booking": {
  "bookingId": "EVT123456",
  "customer": "Ravi Sharma",
  "event": "Wedding, guest 800",
  "vegPlates": 500,
  "nonVegPlates": 300,
  "acRooms": 2,
  "deluxeRooms": 4,
  "total": 8500,
  "taxes": 4500
}
```

### Stay Bookings
```json
"booking": {
  "bookingId": "STAY123456",
  "customer": "Ravi Sharma",
  "roomType": "Double room",
  "rooms": 1,
  "guests": 2,
  "checkIn": "2026-12-16",
  "checkOut": "2026-12-18",
  "total": 4200,
  "taxes": 200
}
```
