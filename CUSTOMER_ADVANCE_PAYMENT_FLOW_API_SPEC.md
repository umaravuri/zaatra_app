# Host-Triggered Customer Advance Payment & Razorpay Flow — Backend API Specification

**Frontend Files:**
- Host: `lib/views/screens/host_updated/host_booking_details_screen.dart`
- Customer Popup Service: `lib/services/customer_payment_request_service.dart`
- Customer Payment Screen: `lib/views/screens/customer/customer_collect_advance_screen.dart`

---

## 1. End-to-End Flow (Zero Assumptions)

1. **Host Triggers Advance Request:**
   - Host opens `HostBookingDetailsScreen` → enters an installment amount in **Request Advance** (`amount > 0`, `amount < total`, `amount <= balance`).
   - Host taps **Collect advance amount** → app calls `POST /api/hosts/bookings/:id/payments` with `{ "kind": "advance", "amount": 45750, "method": "online" }`.
   - **Important:** Backend **must NOT** increment `booking.advance` or `paidAmount` yet. It creates a `pending` `paymentRequest` and notifies the customer.
2. **Customer Receives Popup (Real-Time + Offline Fallback):**
   - **Real-time:** Backend emits Socket.IO `booking:payment_requested` to `user:<customerId>` (plus push notification).
   - **Offline recovery:** When the customer opens the app / Home / My Bookings, app calls `GET /api/bookings/payment-requests/pending` and displays the popup if any `pending` request exists.
   - Customer sees **Advance Payment Request** (`Later` | `Pay`).
3. **Customer Selects Payment Method (`CustomerCollectAdvanceScreen`):**
   - Tapping **Pay** opens `CustomerCollectAdvanceScreen` with 5 options:
     1. `UPI`
     2. `Credit/debit card`
     3. `Net Banking`
     4. `Cash`
     5. `Pay later`
4. **Checkout & Settlement:**
   - **Online (`UPI`, `Credit/debit card`, `Net Banking`):**
     - App calls `POST /api/bookings/:id/payment-requests/:requestId/pay`.
     - Backend reads `amount` **directly from the stored `paymentRequestId` in DB** (never trust client-sent amount), creates a Razorpay order, and returns `{ orderId, amount, currency, keyId }`.
     - App opens Razorpay checkout. On success, app calls `POST /api/payments/verify` with `paymentRequestId`, `razorpay_order_id`, `razorpay_payment_id`, `razorpay_signature`.
     - Backend verifies signature, marks `paymentRequest.status = "paid"` (idempotent), increments `booking.advance`, recalculates `balance = total - advance`, and emits `booking:payment_updated` to the host.
     - **Safety Net:** Backend must also handle Razorpay's `payment.captured` webhook (with idempotency check `paymentRequest.status !== "paid"`) in case the customer's network drops before `/verify` completes.
   - **Cash:**
     - App calls `POST /api/bookings/:id/payment-requests/:requestId/cash-intent`.
     - Backend updates `paymentRequest.status = "cash_selected"` and notifies the host.
   - **Pay later:**
     - App pops back; `paymentRequest.status` remains `"pending"`.

---

## 2. `paymentRequest` Schema & State Machine

```text
pending  ──(Razorpay /verify or webhook)──▶  paid
   │
   ├──(Customer selects Cash)─────────────▶  cash_selected
   │
   └──(Host/Booking cancelled)────────────▶  cancelled
```

Each `paymentRequest` subdocument on `Booking`:
```json
{
  "requestId": "REQ-1796821000123",
  "kind": "advance",
  "amount": 45750,
  "method": "online",
  "status": "pending",
  "razorpayOrderId": "",
  "transactionId": "",
  "requestedAt": "2026-12-10T07:00:00.000Z",
  "paidAt": null,
  "requestedByHostId": "HOST-101"
}
```

---

## 3. Required Backend Endpoints

### A. Host: Create Advance Payment Request
`POST /api/hosts/bookings/:id/payments`
- **Headers:** `Authorization: Bearer <HOST_JWT>`
- **Request Body:**
  ```json
  {
    "kind": "advance",
    "amount": 45750,
    "method": "online"
  }
  ```
- **Validation:**
  - `amount > 0`, `amount < booking.total`, `amount <= booking.balance`.
  - Booking status must be `upcoming` or `active`, with `balance > 0`.
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "isPendingCustomerPayment": true,
    "message": "Advance payment request of ₹45,750 sent to customer.",
    "paymentRequest": {
      "requestId": "REQ-1796821000123",
      "bookingId": "BK-1001",
      "propertyName": "Grand Royal Convention",
      "kind": "advance",
      "amount": 45750,
      "method": "online",
      "status": "pending"
    }
  }
  ```
- **Side Effects:** Emit Socket.IO `booking:payment_requested` to `user:<customerId>` with the `paymentRequest` object, and send push notification.

---

### B. Customer: Fetch Pending Payment Requests (Offline Fallback)
`GET /api/bookings/payment-requests/pending`
- **Headers:** `Authorization: Bearer <CUSTOMER_JWT>`
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "requests": [
      {
        "requestId": "REQ-1796821000123",
        "bookingId": "BK-1001",
        "propertyName": "Grand Royal Convention",
        "amount": 45750,
        "status": "pending",
        "requestedAt": "2026-12-10T07:00:00.000Z"
      }
    ]
  }
  ```

---

### C. Customer: Create Razorpay Order for Payment Request
`POST /api/bookings/:id/payment-requests/:requestId/pay`
- **Headers:** `Authorization: Bearer <CUSTOMER_JWT>`
- **Request Body:** `{ "method": "UPI" }` *(or `"Credit/debit card"`, `"Net Banking"`)*
- **Validation:**
  - Verify `paymentRequest.status === "pending"` and belongs to the authenticated customer.
  - **Source of Truth:** Read `amount` from `paymentRequest.amount` in DB (convert to paise: `amount * 100`). Never trust client-sent amount.
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "orderId": "order_Pxyz123456",
    "amount": 4575000,
    "currency": "INR",
    "keyId": "rzp_live_or_test_key"
  }
  ```

---

### D. Customer: Record Cash Intent
`POST /api/bookings/:id/payment-requests/:requestId/cash-intent`
- **Headers:** `Authorization: Bearer <CUSTOMER_JWT>`
- **Request Body:** `{ "method": "Cash" }`
- **Behavior:** Set `paymentRequest.status = "cash_selected"` and notify the host. Do **not** increment `advance` until the host collects cash on-spot.
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Cash payment intent recorded."
  }
  ```

---

### E. Customer: Verify Razorpay Payment & Webhook
`POST /api/payments/verify`
- **Headers:** `Authorization: Bearer <CUSTOMER_JWT>`
- **Request Body:**
  ```json
  {
    "bookingId": "BK-1001",
    "paymentRequestId": "REQ-1796821000123",
    "razorpay_order_id": "order_Pxyz123456",
    "razorpay_payment_id": "pay_Pxyz987654",
    "razorpay_signature": "sig_..."
  }
  ```
- **Behavior (Idempotent):**
  1. Verify Razorpay signature.
  2. If `paymentRequest.status === "paid"`, return `200 OK` immediately (idempotent).
  3. Otherwise, set `paymentRequest.status = "paid"`, `paidAt = now`, `transactionId = razorpay_payment_id`.
  4. Increment `booking.advance += paymentRequest.amount`, recalculate `booking.balance = booking.total - booking.advance`, set `advanceMethod = "Online"`.
  5. Emit Socket.IO `booking:payment_updated` to the host (`user:<hostId>`).
- **Webhook (`payment.captured`):** Perform the exact same idempotent steps 2–5 if `paymentRequest.status !== "paid"`.

---

## 4. Socket.IO Events

| Event | Target Room | Payload |
| :--- | :--- | :--- |
| `booking:payment_requested` | `user:<customerId>` | `{ requestId, bookingId, propertyName, amount, status: "pending" }` |
| `booking:payment_updated` | `user:<hostId>` | `{ bookingId, advance, balance, advanceMethod, paymentStatus }` |
