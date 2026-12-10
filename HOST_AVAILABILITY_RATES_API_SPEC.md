# Host Availability, Venue Rates & Slot Management — API Specification

This document details the screens in the **Host Availability & Rates** module, their expected data contracts, and the APIs already integrated in `lib/services/host_api_service.dart`.

---

## New / Required Backend Fields to Add

| Field | Type | Endpoint(s) | Purpose |
| :--- | :--- | :--- | :--- |
| `isEvent` (or `propertyType`) | `bool` (`"event"` \| `"stay"`) | `GET /hosts/availability`, `GET /hosts/rates` | Switches **Book Offline** (Event vs Stay) and **Venue Rates** (2 slots vs 1 price). Defaults to `true` if omitted. |
| `slotTimes` | `{ slot1, slot2 }` | `GET /hosts/availability` | Pre-fills **Change Timings** (`HostSlotTimingsScreen`) and **Date Detail** slot times. |
| `halls` | `string[]` | `GET /hosts/availability`, `GET /hosts/rates` | Shows hall chips (`Main Hall 1`, `Main Hall 2`, etc.) **only when `halls.length > 1`**. |
| `stayRate` (or `price`) | `number` | `GET /hosts/rates` | Pre-fills and displays the single daily price for **Stay** properties. |
| `booking` object | `object` | `GET /hosts/availability` | Populates `ZAATRA Booked` details (`customer`, `event`, `vegPlates`, `nonVegPlates`, `acRooms`, `deluxeRooms`, `total`, `taxes`). |

---

## Already-Integrated APIs (`HostApiService`)

| Feature | Method | Endpoint | Used By |
| :--- | :--- | :--- | :--- |
| Fetch Availability | `GET` | `/hosts/availability?hall=&year=&month=` | `HostAvailabilityRatesScreen`, `HostDateDetailScreen`, `HostBlockDatesScreen`, `HostSlotTimingsScreen` |
| Block Dates / Slots | `POST` | `/hosts/availability/block` | `HostBlockDatesScreen` |
| Unblock Dates / Slots | `POST` | `/hosts/availability/unblock` | `HostDateDetailScreen` |
| Update Slot Timings | `PUT` | `/hosts/availability/timings` | `HostSlotTimingsScreen` |
| Fetch Rates | `GET` | `/hosts/rates?hall=&year=&month=` | `HostVenueRatesView` |
| Update Rates | `PUT` | `/hosts/rates` | `HostVenueRatesView` |
| Book Offline | `POST` | `/hosts/bookings/offline` | `HostBookOfflineScreen` |

---

## 1. Availability Calendar Screen (`HostAvailabilityRatesScreen`)
**File:** `lib/views/screens/host_updated/host_availability_screen.dart`

### UI Behavior
- Displays a monthly calendar with two stacked slot boxes per date (`slot1` on top, `slot2` on bottom) when at least one slot is non-available (`zaatra`, `offline`, `blocked`).
- Dates where both slots are `available` show only the day number.
- Past dates (before today) are muted and non-tappable.
- Tapping an active/future date opens `HostDateDetailScreen`.

### Integrated API: `GET /hosts/availability`
**Query Params:** `hall`, `year`, `month`

**Expected Response:**
```json
{
  "success": true,
  "isEvent": true,
  "propertyType": "event",
  "hall": "Main Hall 1",
  "halls": ["Main Hall 1", "Main Hall 2"],
  "slotTimes": {
    "slot1": "06:00 AM - 01:00 PM",
    "slot2": "04:00 PM - 11:00 PM"
  },
  "days": {
    "04-17": {
      "slot1": { "state": "available" },
      "slot2": {
        "state": "zaatra",
        "booking": {
          "customer": "Ravi Sharma",
          "event": "Wedding, guest 800",
          "vegPlates": 500,
          "nonVegPlates": 300,
          "acRooms": 2,
          "deluxeRooms": 4,
          "total": 8500,
          "taxes": 4500
        }
      }
    }
  },
  "summary": {
    "zaatra": { "days": 3, "slots": 4 },
    "offline": { "days": 3, "slots": 3 },
    "blocked": { "days": 1, "slots": 2 },
    "available": { "days": 23, "slots": 51 }
  }
}
```
> **Note:** `isEvent` (boolean) or `propertyType` (`"event"` | `"stay"`) determines whether **Book Offline** opens the Event or Stay form, and whether **Venue Rates** renders Event (2-slot) or Stay (1-price) mode.

---

## 2. Venue Rates Screen (`HostVenueRatesView`)
**File:** `lib/views/screens/host_updated/host_venue_rates_view.dart`

### UI Behavior
- **Event Property (`isEvent == true`):**
  - Hall selector chips (`Main Hall 1`, `Main Hall 2`, etc.) are shown **only when `halls.length > 1`**.
  - Calendar cells display **2 prices per date** (`slot1` and `slot2`).
  - Form has **Rate change from**, **Rate change to**, **1st Slot**, and **2nd Slot** (no "In case of stay" field).
- **Stay Property (`isEvent == false`):**
  - Hall selector chips are hidden.
  - Calendar cells display **1 price per date** (`stayRate` / `price` / `slot1`).
  - Form has **Rate change from**, **Rate change to**, and a single **Price** field.
- Past dates are muted in the calendar and disabled in the date picker.

### Integrated APIs
1. **`GET /hosts/rates?hall=&year=&month=`**
   **Expected Response:**
   ```json
   {
     "success": true,
     "isEvent": true,
     "propertyType": "event",
     "halls": ["Main Hall 1", "Main Hall 2"],
     "stayRate": 4500,
     "days": {
       "04-01": { "slot1": 80000, "slot2": 85000 },
       "04-02": { "stayRate": 4500 }
     }
   }
   ```
2. **`PUT /hosts/rates`**
   **Request Body:**
   ```json
   {
     "hall": "Main Hall 1",
     "from": "09-03",
     "to": "10-31",
     "slot1": 85000,
     "slot2": 90000,
     "stayRate": 4500
   }
   ```
   *(For Stay properties, `stayRate` is sent alongside `slot1` and `slot2` set to the same price.)*

---

## 3. Host Date Detail Screen (`HostDateDetailScreen`)
**File:** `lib/views/screens/host_updated/host_date_detail_screen.dart`

### UI Behavior
- Opens when a future/today date is tapped on `HostAvailabilityRatesScreen`.
- Displays the dynamic hall header, formatted date, and two slot cards (`1st Slot`, `2nd Slot`).
- **Available slot:** Shows inline **Book Offline**, **Change Timings**, and **Block Slot** buttons.
  - **Book Offline** opens `HostBookOfflineScreen(isEvent: _isEvent, initialDate: widget.date)`.
  - **Change Timings** opens `HostSlotTimingsScreen(hall: widget.hall, slot: slot)`.
  - **Block Slot** opens `HostBlockDatesScreen(hall: widget.hall, initialDate: widget.date)`.
- **Booked (`zaatra`) slot:** Shows `ZAATRA Booked` badge and booking breakdown (`Customer`, `Event`, `Veg Plate`, `Non Veg Plate`, `AC Rooms`, `Deluxe Rooms`, `Total`).
- **Blocked slot:** Shows `Blocked` badge (with reason) and an **Unblock** button.

### Integrated APIs
- `GET /hosts/availability?hall=&year=&month=`
- `POST /hosts/availability/unblock`
  **Request Body:**
  ```json
  {
    "hall": "Main Hall 1",
    "dates": ["04-17"],
    "slots": [1]
  }
  ```

---

## 4. Block Slot / Date Screen (`HostBlockDatesScreen`)
**File:** `lib/views/screens/host_updated/host_block_dates_screen.dart`

### UI Behavior
- Opens when **Block Slot** is tapped on `HostDateDetailScreen`.
- Multi-date calendar (past dates disabled) + **Reasons for blocking** (`Maintenance`, `Personal`, `Festive`, `Other`).
- Three bottom action buttons:
  - **Block `<dates>`** → blocks both slots (`slots: [1, 2]`)
  - **Block 1st slot** → blocks slot 1 (`slots: [1]`)
  - **Block 2nd slot** → blocks slot 2 (`slots: [2]`)

### Integrated API: `POST /hosts/availability/block`
**Request Body:**
```json
{
  "hall": "Main Hall 1",
  "dates": ["04-17", "04-23"],
  "slots": [1, 2],
  "reason": "Maintenance"
}
```

---

## 5. Change Timings Screen (`HostSlotTimingsScreen`)
**File:** `lib/views/screens/host_updated/host_slot_timings_screen.dart`

### UI Behavior
- Opens when **Change Timings** is tapped on `HostDateDetailScreen` (passes `hall` and `slot: 1 | 2`).
- Displays the selected slot's start/end time in 12-hour format (`HH:MM` | `AM/PM`) using a 12-hour `showTimePicker`.
- Tapping **Save Changes** validates that end > start (and 2nd slot starts after 1st slot ends) and submits both slots.

### Integrated APIs
1. `GET /hosts/availability?hall=&year=&month=` (reads `slotTimes.slot1` and `slotTimes.slot2`; falls back to defaults if `slotTimes` is omitted)
2. **`PUT /hosts/availability/timings`**
   **Request Body:**
   ```json
   {
     "slot1": "06:00 AM - 01:00 PM",
     "slot2": "04:00 PM - 11:00 PM"
   }
   ```

---

## 6. Book Offline — Event (`HostBookOfflineScreen(isEvent: true)`)
**File:** `lib/views/screens/host_updated/host_book_offline_screen.dart`

### UI Behavior
- Opens when **Book Offline** is tapped on `HostDateDetailScreen` for an **Event** property (`isEvent == true`), with `initialDate` pre-selected.
- Fields: Hall, Event Date, Slot (`1st slot` / `2nd slot`), Event Type (`Birthday`, `Reception`, `Wedding`, `Engagement`, `Corporate`, `Other`), Guests, Veg Plate, Non-Veg Plate, Deluxe Rooms, Customer Name, Mobile Number, Total, Advance, Payment Method (`Cash` / `UPI` / `Other`).

### Integrated API: `POST /hosts/bookings/offline`
**Request Body:**
```json
{
  "type": "event",
  "hall": "Main Hall 1",
  "date": "2026-04-17",
  "slot": 1,
  "eventType": "Wedding",
  "guests": 900,
  "vegPlates": 400,
  "nonVegPlates": 500,
  "customerName": "Ravi Sharma",
  "mobile": "+91 1234567890",
  "total": 8000,
  "advance": 4000,
  "paymentMethod": "Cash"
}
```

---

## 7. Book Offline — Stay (`HostBookOfflineScreen(isEvent: false)`)
**File:** `lib/views/screens/host_updated/host_book_offline_screen.dart`

### UI Behavior
- Opens when **Book Offline** is tapped on `HostDateDetailScreen` for a **Stay** property (`isEvent == false`), with `initialDate` pre-selected.
- Fields: Check-in Date & Time, Check-out Date & Time, Room Type (`Standard room`, `Deluxe room`, `Suite`), Rooms count, Adults, Children, Customer Name, Mobile Number, Total, Advance, Payment Method (`Cash` / `UPI` / `Other`), Reference ID.

### Integrated API: `POST /hosts/bookings/offline`
**Request Body:**
```json
{
  "type": "stay",
  "checkIn": "2026-04-17T11:00:00",
  "checkOut": "2026-04-18T10:00:00",
  "roomType": "Deluxe room",
  "rooms": 4,
  "adults": 4,
  "children": 0,
  "customerName": "Kumar",
  "mobile": "+91 1234567890",
  "total": 5400,
  "advance": 1000,
  "paymentMethod": "UPI",
  "reference": "Ref12345"
}
```
