# Guest Payment Mode (`online_zaatra` vs `direct_cards`) — Flow, Frontend & Backend Specification

**Onboarding Screen:** `lib/views/screens/host_updated/host_screen_23_guest_pay.dart` (`Guest Pay`)

---

## 1. End-to-End Flow

During Property Registration (Step 3), the Host chooses one of two payment modes:
1. **`online_zaatra` (Online via Zaatra):**
   - Zaatra handles guest payments via Razorpay and sends payouts to the host's bank account.
   - **Customer Checkout:** Launches Zaatra Razorpay checkout.
   - **Host `View Details`:** Host can enter an advance amount and tap **Collect advance amount** to trigger an online payment request to the customer.
2. **`direct_cards` (Direct / Offline via Host's Own Gateway):**
   - Host charges guests directly/offline through their own payment gateway.
   - **Customer Checkout:** Skips Zaatra Razorpay and confirms booking as direct/pay-at-property.
   - **Host `View Details`:** **Collect advance amount** (online payment request) is **hidden/disabled**; host collects payment directly.

---

## 2. Frontend Changes

### A. `HostBooking` Model (`lib/models/host_booking_model.dart`)
- Add `final String paymentMode;` (default `'online_zaatra'`, parsed from `map['paymentMode'] ?? map['guestPaymentMode'] ?? 'online_zaatra'`).

### B. Host View Details (`lib/views/screens/host_updated/host_booking_details_screen.dart`)
- In `_paymentCard(HostBooking b)`:
  - Show **Request Advance** + **Collect advance amount** **only when `b.paymentMode != 'direct_cards'`**.
  - When `b.paymentMode == 'direct_cards'`, display: `"Direct payment property — collect payment directly via your gateway."`

### C. Customer Checkout
- Read `paymentMode` from property/booking details; if `'direct_cards'`, bypass Razorpay and show direct/offline payment confirmation.

---

## 3. Required Backend Changes

1. **Step 3 Save (`POST /api/hosts/properties/step3`):** *(Already Integrated)*
   - Stores `guestPaymentDetails.paymentMode` (`"online_zaatra"` | `"direct_cards"`).
2. **Host Bookings (`GET /api/hosts/bookings` & `GET /api/hosts/bookings/:id`):**
   - Include `"paymentMode": "online_zaatra" | "direct_cards"` on each booking object (resolved from the property's `guestPaymentDetails.paymentMode`).
3. **Host Payment Request Guard (`POST /api/hosts/bookings/:id/payments`):**
   - When `kind === "advance"` and `method.toLowerCase() === "online"`, check the property's `paymentMode`.
   - If `paymentMode === "direct_cards"`, return `400` / `403`:
     ```json
     {
       "success": false,
       "message": "Online payment requests are disabled for direct-payment properties."
     }
     ```
4. **Customer Property & Checkout (`GET /api/properties/:id`, `POST /api/bookings`):**
   - Return `paymentMode` (`"online_zaatra"` | `"direct_cards"`) so the Customer app knows whether to launch Zaatra Razorpay or use direct payment.
