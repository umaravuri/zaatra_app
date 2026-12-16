# Backend Conversation & Negotiation Issues (`Zaatra_Backend-main`)

This document summarizes the backend gaps identified in `Zaatra_Backend-main` for the Customer ↔ Host conversation and negotiation module.

---

## 1. Initial Inquiry Does Not Create an Offer Card
- **File:** `src/controllers/property.controller.js` (`messagePropertyHost`, `POST /api/properties/:id/message-host`)
- **Current Behavior:** Only creates a plain text message (`messageType: "text"`) and sets `activeOfferStatus: "none"`.
- **Expected Behavior:** When a customer starts an inquiry with Stay/Event booking details (`moduleType`, `details`, `price`, `taxes`), the backend should:
  1. Create an initial `offer_card` message (`messageType: "offer_card"`, `offerStatus: "pending"`, 20-minute `expiresAt`) in `conv.messages` and set `conv.activeOfferStatus = "pending"`.
  2. Emit `chat:new_message` and `chat:offer_updated` to the **Host** (`getHostTargets(conv)`) so the Host immediately sees the Offer Card in **Dashboard > Messages** and **Host Conversation** (with **Accept / Counter offer / Decline**).
  3. Return `request` and `offer` in the `201` response so the Customer's **Request Changes** and **Accept & Continue** buttons stay active.
- *(Note: `POST /api/customer/messages/:id/request-change` and `POST /api/hosts/messages/:id/counter-offer` in `conversationNegotiation.controller.js` **do** create `offer_card` messages properly.)*

---

## 2. Missing Authentication (`optionalAuth` Instead of Required Auth)
- **Files:**
  - `src/routes/host.routes.js` (lines 220–225): `GET /messages`, `GET /messages/:id`, `POST /messages/:id`, `POST /messages/:id/respond`, `POST /messages/:id/counter-offer`
  - `src/routes/customerDashboard.routes.js` (lines 44–47): `GET /messages/:id`, `POST /messages/:id`, `POST /messages/:id/request-change`, `POST /messages/:id/restart`
- **Current Behavior:** All of these routes use `optionalAuth`, allowing unauthenticated requests or requests relying on spoofable query/header IDs.
- **Expected Behavior:** Replace `optionalAuth` with `authMiddleware` so every conversation/negotiation endpoint requires a valid JWT.

---

## 3. Missing Ownership Checks on `:id` Conversation Endpoints
- **File:** `src/controllers/conversationNegotiation.controller.js`
- **Current Behavior:**
  - `getHostConversationThread`, `sendHostMessage`, `respondToHostOffer`, and `sendHostCounterOffer` look up the conversation solely by `:id` (`findConversationByIdentifier`) without verifying that `conv.hostId` (or `conv.propertyId`) belongs to the authenticated host.
  - `getCustomerConversationThread`, `sendCustomerMessage`, `requestCustomerChange`, and `restartCustomerOffer` look up the conversation solely by `:id` without verifying that `conv.participantId` / `conv.participantPhone` matches the authenticated customer.
- **Expected Behavior:** Enforce ownership checks on every `:id` handler and return `403 Forbidden` if the authenticated user is not a participant/host of that conversation.
