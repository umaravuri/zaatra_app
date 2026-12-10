# Host Booking View Details (`HostBookingDetailsScreen`) — Flow & Backend API Specification

**Frontend File:** `lib/views/screens/host_updated/host_booking_details_screen.dart`  
**Navigation Entry:** Tapping **View Details** on any booking card in **My Bookings** (`HostBookingsListScreen`).

---

## 1. Screen Structure

The screen has **two cards** plus an optional **Cancel booking** button below Card 2:

### Card 1 — Booking Details (Read-Only)
Displays customer and event/stay information with no edit controls:
- **Event / Stay** (`eventType` or `"Stay"`)
- **Booking Date** (`bookingDate`)
- **Time** (`startText` and `endText`)
- **Guests** (`guests` members)
- **Customers** (`customerName`)
- **Mobile No** (`mobile`)

### Card 2 — Payments & Actions
1. **Total Amount:** Read-only (`total`).
2. **Advance:** Displays total advance paid so far (`advance` + `advanceMethod`).
3. **Request Advance (Editable, numeric-only):**
   - Host enters an installment amount (`> 0` and `< total`).
   - Tapping **Collect advance amount** triggers a **customer-side payment request** (`POST /hosts/bookings/:id/payments` with `kind: "advance"`, `method: "online"`, `amount`).
   - Customers can pay in **any number of installments** (e.g., `50,000`, `40,000`, `10,000`, `30,000`, `60,000` out of `2,00,000`). Every payment except the final balance settlement is an **advance** payment.
4. **Balance Amount:** Backend-calculated remaining amount (`balance` / `due` = `total - advancePaid`).
5. **Balance due on:** Due date string (`balanceDueOn`).
6. **Collect Balance amount:** Final payment collection (`HostCollectPaymentScreen(isAdvance: false)` → `POST /hosts/bookings/:id/payments` with `kind: "balance"`).
7. **2×2 Action Grid:**
   - **Get OTP 1** → Booking confirmation / check-in (`POST /hosts/bookings/:id/otp` with `otpNumber: 1`)
   - **Get OTP 2** → Checkout / completion (`POST /hosts/bookings/:id/otp` with `otpNumber: 2`)
   - **Edit Event** → **Enabled only for `upcoming` events**
   - **Get support** → Placeholder (to be wired later)

---

## 2. Variations by Booking Status

| Element / Action | `upcoming` | `active` | `completed` | `cancelled` |
| :--- | :---: | :---: | :---: | :---: |
| **Card 1 (Details)** | Shown | Shown | Shown | Shown |
| **Total / Advance / Balance** | Shown | Shown | Shown | Shown |
| **Request Advance + Collect advance amount** | Enabled (if `due > 0`) | Enabled (if `due > 0`) | Hidden | Hidden |
| **Collect Balance amount** | Enabled (if `due > 0`) | Enabled (if `due > 0`) | Hidden | Hidden |
| **Get OTP 1** (Confirmation) | Enabled (if `!otp1Done`) | Enabled (if `!otp1Done`) | Disabled | Disabled |
| **Get OTP 2** (Checkout) | Disabled | Enabled (if `otp1Done && !otp2Done`) | Disabled | Disabled |
| **Edit Event** | **Enabled** (if `isEvent`) | **Disabled** | **Disabled** | **Disabled** |
| **Get support** | Enabled | Enabled | Enabled | Enabled |
| **Cancel booking** | Shown | Shown | Hidden | Hidden |

---

## 3. End-to-End Flow

1. **Fetch Booking Details:** Host taps **View Details** → app calls `GET /hosts/bookings/:id`.
2. **Advance Installments:**
   - Host types an amount (`< total`) in **Request Advance** and taps **Collect advance amount**.
   - App calls `POST /hosts/bookings/:id/payments` (`kind: "advance"`, `amount`, `method: "online"`).
   - Backend creates a pending payment request for the customer. Once the customer pays, backend adds it to `advance` and recalculates `balance = total - advance`.
3. **Final Balance Payment:**
   - Host taps **Collect Balance amount** → opens `HostCollectPaymentScreen(isAdvance: false)` → calls `POST /hosts/bookings/:id/payments` (`kind: "balance"`).
4. **OTP 1 (Confirmation) & OTP 2 (Checkout):**
   - Host taps **Get OTP 1** (during confirmation) or **Get OTP 2** (during checkout) → enters OTP → calls `POST /hosts/bookings/:id/otp` (`otpNumber: 1 | 2`, `otp`).
   - Backend marks `otp1Done = true` (transitions `upcoming` → `active`) or `otp2Done = true` (transitions `active` → `completed`).
5. **Cancel Booking:**
   - Host taps **Cancel booking** → `POST /hosts/bookings/:id/cancel` (`reason`).

---

## 4. Required & Integrated Backend APIs

### A. `GET /api/hosts/bookings/:id` (Already Integrated)
**Expected Response:**
```json
{
  "success": true,
  "booking": {
    "id": "BK-1001",
    "confirmId": "CONF-1001",
    "status": "upcoming",
    "isEvent": true,
    "eventType": "Wedding",
    "propertyName": "Grand Royal Convention",
    "unitName": "Main Hall 1",
    "bookingDate": "10th Oct 2026 , 10:00 AM",
    "startText": "11th Oct 2026 , 10:00 AM",
    "endText": "11th Oct 2026 , 11:00 PM",
    "guests": 200,
    "customerName": "Suresh Reddy",
    "mobile": "+91 000-000-0000",
    "total": 200000,
    "advance": 50000,
    "advanceMethod": "Cash",
    "balance": 150000,
    "balanceDueOn": "March 27 , 2026",
    "otp1Done": false,
    "otp2Done": false
  }
}
```

### B. `POST /api/hosts/bookings/:id/payments` (Already Integrated — Needs Installment & Customer Request Support)
**Request Body:**
```json
{
  "kind": "advance",
  "amount": 50000,
  "method": "online"
}
```
**Backend Requirements:**
- Support **multiple `advance` installments** per booking (accumulate `advance` and update `balance = total - advance`).
- When `kind == "advance"` and `method == "online"`, trigger a **customer-side payment request** notification/prompt for `amount`.
- Validate `amount > 0` and `amount < total` for `advance` requests.
- When `kind == "balance"`, settle the remaining `balance`.

### C. `POST /api/hosts/bookings/:id/otp` (Already Integrated)
**Request Body:**
```json
{
  "otpNumber": 1,
  "otp": "1234"
}
```
- `otpNumber: 1`: Confirms booking / check-in (`otp1Done = true`, `status: "active"`).
- `otpNumber: 2`: Completes checkout (`otp2Done = true`, `status: "completed"`).

### D. `POST /api/hosts/bookings/:id/cancel` (Already Integrated)
**Request Body:**
```json
{
  "reason": "Host unavailable"
}
```
