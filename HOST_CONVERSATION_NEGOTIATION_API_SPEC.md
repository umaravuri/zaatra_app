# Zaatra Conversation & Negotiation Module — Detailed Screen & Backend API Specification

**Tech Stack:** Flutter (Frontend) | Node.js + Express + Socket.IO (Backend) | MongoDB + Mongoose (Database)  
**Scope:** Customer ↔ Host (Stay & Event) & Driver Inbox, Real-Time Chat, Negotiation Offer Cards, Counter-Offers, Request Changes, 20-Minute SLA Timer, and Booking Handoff.

---

## 1. Screen-by-Screen UI & Behavior Breakdown

### Screen 1: Host Inbox (`HostMessagesScreen`)
**File:** `lib/views/screens/host_updated/host_messages_screen.dart`
- **Header:** Centered `Messages` title.
- **Segmented Tabs:**
  - `Messages (<count>)` → calls `GET /api/hosts/messages?filter=messages` (regular message threads only).
  - `Requests (<count>)` → calls `GET /api/hosts/messages?filter=requests` (threads with `activeOfferStatus` in `["pending", "expired"]`).
- **Thread Card Elements:**
  - Customer/Driver avatar & name
  - `Stay` or `Event` pill badge (`moduleType`)
  - Property name & last message preview
  - Timestamp + unread count badge
  - Offer status tag (`Pending`, `Expired`, `Accepted`, `Declined`)
- **Action:** Tapping a thread opens `HostConversationScreen(conversationId)`.

---

### Screen 2: Host Request & Chat (`HostConversationScreen`)
**File:** `lib/views/screens/host_updated/host_conversation_screen.dart`
- **Top Countdown Banner:** Visible when `activeOfferStatus == "pending"` and `expiresAt != null`. Displays live `Reply within MM:SS to avoid cancellation`.
- **Chat Thread:**
  - Plain-text messages (`text`, sender, timestamp).
  - Inline **Offer Card** displaying:
    - Customer name, Property name, `Stay` or `Event` terms:
      - **Event:** `Event`, `Date`, `Time`, `Hall`, `Guest`, `Veg plate`, `Non veg plate`, `AC rooms`, `Deluxe rooms`
      - **Stay:** `Check-in`, `Check-out`, `Room Type`, `Rooms`, `Adults`, `Children`
    - `Amount : ₹X + ₹Y Taxes and charges`
  - **Offer Card Actions (enabled only when `offerStatus == "pending"` and `now <= expiresAt`):**
    1. **Accept** → confirmation dialog → `POST /api/hosts/messages/:id/respond` (`{ "action": "accept" }`) → locks card as `Accepted`, creates `Booking`, routes to **Booking Success**.
    2. **Counter offer** → pushes `HostCounterOfferScreen` pre-filled with current terms.
    3. **Decline** → confirmation dialog → `POST /api/hosts/messages/:id/respond` (`{ "action": "decline" }`) → locks card as `Declined`; plain-text chat remains open.
- **Bottom Composer:** `Type a message...` input + Send button (`POST /api/hosts/messages/:id`).

---

### Screen 3: Host Counter-Offer Form (`HostCounterOfferScreen`)
**File:** `lib/views/screens/host_updated/host_counter_offer_screen.dart`
- **Pre-filled Editable Fields:**
  - **If `moduleType == "event"`:** `Event`, `Date`, `Time`, `Hall`, `Guest`, `Veg plate`, `Non veg plate`, `AC rooms`, `Deluxe rooms`, `Price (₹)`, `Taxes and charges (₹)`.
  - **If `moduleType == "stay"`:** `Check-in`, `Check-out`, `Room Type`, `Rooms`, `Adults`, `Children`, `Price (₹)`, `Taxes and charges (₹)`.
- **CTA:** **Send** → validates `price > 0` → calls `POST /api/hosts/messages/:id/counter-offer` → marks previous offer `"countered"`, inserts new `"pending"` offer, resets 20-min timer, and emits `chat:new_message` to Customer.

---

### Screen 4 & 5: Customer Stay & Event Chat (`StayHostChatScreen` / `EventHostChatScreen`)
**Files:** `lib/views/screens/customer/customer-stay/stay_host_chat_screen.dart`, `event_host_chat_screen.dart`
- **Header:** Host/Property name + `Stay` / `Event` context.
- **Inline Offer Cards:**
  - Older offers show muted `Countered` tag with disabled buttons.
  - Latest `pending` offer shows two buttons:
    1. **Accept & Continue** → locks negotiated terms and routes to **Booking Summary → Razorpay Payment**.
    2. **Request Changes** → pushes `StayRequestChangeScreen` or `EventRequestChangeScreen`.
  - If `offerStatus == "expired"`: shows `Expired` badge + **Restart Request** button (`POST /api/customer/messages/:id/restart`).
- **Bottom Composer:** Plain-text message input.

---

### Screen 6 & 7: Customer Request Change Forms (`StayRequestChangeScreen` / `EventRequestChangeScreen`)
**Files:** `stay_request_change_screen.dart`, `event_request_change_screen.dart`
- **Pre-filled Editable Fields:** Same Stay or Event fields as `HostCounterOfferScreen`.
- **Pricing UI:** Shows strikethrough previous price (`Rs. 85,000`) + `+ ₹Y taxes and charges`, plus editable `Your Proposed Price (₹)` input.
- **Note:** Optional `Share message here` multi-line input.
- **CTA:** **Save & next** → calls `POST /api/customer/messages/:id/request-change` → resets 20-min timer and notifies Host.

---

## 2. Backend API Reference

### A. Host Inbox
`GET /api/hosts/messages?filter=messages|requests`
- **Headers:** `Authorization: Bearer <HOST_JWT>`
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "allCount": 3,
    "requestsCount": 1,
    "conversations": [
      {
        "id": "CONV-101",
        "moduleType": "event",
        "customerName": "Suresh Reddy",
        "propertyName": "Grand Royal Convention",
        "lastMessage": "Is the hall free on 15 Sep?",
        "unreadCount": 2,
        "activeOfferStatus": "pending",
        "expiresAt": "2026-12-10T14:30:00.000Z"
      }
    ]
  }
  ```

### B. Get Conversation Thread
`GET /api/hosts/messages/:id` *(and Customer equivalent `GET /api/customer/messages/:id`)*
- Marks unread messages as read.
- Returns `conversation` (`id`, `moduleType`, `customerName`, `propertyName`, `activeOfferStatus`, `expiresAt`), `messages[]`, and latest `request` (`offerId`, `offerStatus`, `expiresAt`, `details`, `price`, `taxes`).

### C. Send Plain-Text Message
`POST /api/hosts/messages/:id` *(and `POST /api/customer/messages/:id`)*
- **Request Body:** `{ "text": "Yes, the hall is available." }`
- **Side Effect:** Emits `chat:new_message` to recipient's `user:<id>` room.

### D. Host Accept / Decline Offer
`POST /api/hosts/messages/:id/respond`
- **Request Body:** `{ "action": "accept" }` *(or `"decline"`)*
- **Validation:** Reject with `400` / `409` if `offerStatus !== "pending"` or `now > expiresAt`.
- **Side Effect:** On `accept`, creates confirmed `Booking` and returns `{ success: true, bookingId, conversation }`. Emits `chat:offer_updated`.

### E. Host Counter-Offer
`POST /api/hosts/messages/:id/counter-offer`
- **Request Body:** `{ "moduleType": "event"|"stay", "details": { ... }, "price": 85000, "taxes": 4500 }`
- **Side Effect:** Marks previous `pending` offer `"countered"`, creates new `"pending"` offer with `expiresAt = now + 20m`, emits `chat:new_message` & `chat:offer_updated`.

### F. Customer Request Changes
`POST /api/customer/messages/:id/request-change`
- **Request Body:** `{ "moduleType": "event"|"stay", "details": { ... }, "price": 75000, "taxes": 4500, "note": "Can we do 75k?" }`
- **Side Effect:** Same as Counter-Offer; resets 20-min timer and notifies Host.

### G. Customer Restart Expired Request
`POST /api/customer/messages/:id/restart`
- **Side Effect:** Clones previous expired offer into a new `"pending"` offer with `expiresAt = now + 20m`.

---

## 3. Socket.IO Events & Expiration Worker

| Event | Target Room | Payload |
| :--- | :--- | :--- |
| `chat:new_message` | `user:<recipientId>` | `{ conversationId, message }` |
| `chat:offer_updated` | `user:<customerId>`, `user:<hostId>` | `{ conversationId, offerId, offerStatus, expiresAt, bookingId? }` |

- **Expiration Worker (every 30s):** Finds `offer_card`s with `offerStatus == "pending"` and `expiresAt < now`, sets `offerStatus = "expired"` & `activeOfferStatus = "expired"`, and emits `chat:offer_updated`.
