# Backend Change Request: `Messages` vs `Requests` Tab Filtering

## Current Behavior (`Zaatra_Backend-main`)
In `src/controllers/conversationNegotiation.controller.js` (`getHostMessagesInbox`, line 186):
```js
const isRequestThread = (c) => ["pending", "expired"].includes(c.activeOfferStatus || "none");
```
Because of this, any pre-booking **Message Host** inquiry/offer-counter-offer conversation (`activeOfferStatus: "pending"`) is placed in the Host's **Requests** tab instead of **Messages**.

## Required Behavior
1. **Requests Tab (`filter=requests`):**
   - Should **only** include conversations tied to a booking where the host opted for **"review every request"** (`bookingMode === "review_request"` / `requiresHostApproval === true`) instead of instant confirmation.
2. **Messages Tab (`filter=messages`):**
   - Should include **all** customer ↔ host inquiry and offer/counter-offer conversations (from **Message Host**), even when `activeOfferStatus` is `"pending"` or `"expired"`, keeping them out of the **Requests** tab.
3. Update `allCount` and `requestsCount` in `GET /api/hosts/messages` to match this split.
