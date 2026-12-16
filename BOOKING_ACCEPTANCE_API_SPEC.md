# Instant Booking vs. Review Every Request (`bookingAcceptance`) — Flow & Backend API Specification

**Host Unit Screens:**
- Stay Unit: `lib/views/screens/host_updated/host_screen_17_unit_details.dart`
- Event Unit: `lib/views/screens/host_updated/host_event_screen_12_venue_details.dart`

---

## 1. Detailed Desired Flow

During Stay or Event unit registration/editing, the Host selects how customer bookings are accepted (`bookingAcceptance`):

### Mode A: `instant` (Instant Booking)
1. Host selects **Instant Bookings (bookings are instantly confirmed)** → saved on the unit as `bookingAcceptance: "instant"`.
2. When a Customer books this unit (`POST /api/bookings`):
   - Backend **immediately confirms** the booking (`status: "confirmed"`, `tabCategory: "upcoming"`).
   - Backend acquires `SlotLock` (for Event) or decrements room availability (for Stay).
   - **No manual host approval** is required; the booking does **not** go to Host **Requests**.
   - Host receives a **New Booking Confirmed** notification and sees it directly in **My Bookings → Upcoming**.

### Mode B: `review` (Review Every Request)
1. Host selects **Review every request** → saved on the unit as `bookingAcceptance: "review"`.
2. When a Customer submits a booking/inquiry (`POST /api/bookings` or inquiry):
   - Backend creates a **pending** request (`offerStatus: "pending"`, `expiresAt = now + 20 minutes`) and routes it to the Host's **Requests** tab (`HostMessagesScreen` → `HostConversationScreen`).
   - Host sees the 20-minute countdown banner and can:
     - **Accept:** Confirms the booking, acquires `SlotLock`, notifies Customer (`chat:offer_updated`).
     - **Counter offer:** Sends revised terms/price (`HostCounterOfferScreen`), resetting the 20-minute timer.
     - **Decline:** Marks the request `"declined"` and notifies Customer; slot remains free.

---

## 2. Required Backend Support

1. **Unit Storage (`POST /api/hosts/properties/units` & `/units/event`):** *(Already Integrated)*
   - Persist `bookingAcceptance: "instant" | "review"` on each unit.
2. **Property & Unit Fetch (`GET /api/properties/:id`, `GET /api/properties/:id/units`):**
   - Return `bookingAcceptance` (`"instant"` | `"review"`) on every unit object.
3. **Booking Creation (`POST /api/bookings`):**
   - **Server-side source of truth:** Read `unit.bookingAcceptance` from DB (do not trust client-sent status).
   - If `"instant"`: confirm immediately + lock slot/inventory.
   - If `"review"`: create `pending` request in `DriverConversation` with 20-minute `expiresAt` and emit `chat:new_message` to `user:<hostId>`.
