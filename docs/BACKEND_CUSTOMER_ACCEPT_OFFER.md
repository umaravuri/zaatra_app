# Backend Modification Needed: Customer Accept Offer Endpoint

When a customer clicks **Accept & Continue** on a negotiated offer card, the backend currently has no customer-side accept endpoint in `customerDashboard.routes.js` / `conversationNegotiation.controller.js`.

## Required Endpoint
`POST /api/customer/messages/:id/accept` (protected by `authMiddleware` + `verifyCustomerOwnsConversation`)

### Expected Behavior
1. Locate the latest `pending` `offer_card` in `conv.messages` (matching `conv.activeOfferId`).
2. Mark `offerStatus = "accepted"` and `conv.activeOfferStatus = "accepted"`.
3. Create (or update) the `Booking` document using the accepted offer's `proposalData.details`, `price`, and `taxes` (instead of the original property base price), and store `conv.bookingId = booking.bookingId`.
4. Emit `chat:offer_updated` to both customer and host rooms.
5. Return `{ success: true, bookingId, conversation }`.
