# Customer Stay API — Backend Clarification Questions

Below are the questions and ambiguities identified while mapping the 6 Customer Stay APIs to the Flutter UI. No assumptions have been made.

---

## 1. `GET /api/properties/search`
1. **Pagination**: Does `GET /api/properties/search` support `page` and `limit` query parameters? If so, what are the defaults and response pagination fields?
2. **Filter Parameter Types & Values**:
   - What exact values are expected for `propertyType` (e.g. `Resort`, `Hotel`, `Villa`, `Homestay`, or comma-separated)?
   - Are `freeCancellation`, `noPrepayment`, `breakfastIncluded` boolean (`true`/`false`)?
   - What is the range/type for `minRating`, `minPrice`, `maxPrice`, `lat`, `lng`?
3. **Wishlist (`isWishlisted`)**: Is there a wishlist toggle API (e.g. `POST /api/properties/:id/wishlist` or `DELETE /api/properties/:id/wishlist`)?
4. **`recommendedProperties`**: When `count == 0` (or in general), what is the exact schema of items inside `recommendedProperties`? Is it identical to `properties[]`?

---

## 2. `GET /api/properties/:id`
1. **Redundancy between `property` and `details`**: Both `property` (full document) and `details` are returned. Should the UI read exclusively from `details`?
2. **Reviews**:
   - `reviewsSummary.reviews` returns a list of reviews. Is there a separate endpoint for paginated reviews if a property has many reviews, or does `:id` return all of them?
   - Is `createdAt` an ISO-8601 string?
3. **`popularAmenities`**: What are all possible `provisionType` values (e.g. `"Included"`, `"Paid"`, `"On Request"`)?
4. **Property ID**: Should we pass `propertyId` (e.g., `PROP-GOA-101`) or MongoDB `_id` in `:id`? Does the backend accept both?

---

## 3. `POST /api/properties/:id/message-host`
1. **Chat History**: The UI has a chat screen (`StayHostChatScreen`). Is there a `GET /api/properties/:id/messages` (or similar) endpoint to fetch previous messages between the customer and host, or is this strictly a one-way pre-booking question form?
2. **Authentication**: Does `POST /api/properties/:id/message-host` require `Authorization: Bearer <JWT_TOKEN>`, or is it optional when `customerName` and `customerPhone` are provided?

---

## 4. `GET /api/properties/:id/availability`
1. **Unit-Level Amenities / Photos / Bed Info**: The current UI (`SelectRoomScreen`) displays room amenities, bed type, and room photos. Does each item in `units[]` include `amenities`, `photos`, or `bedType`, or should we only render the fields shown in the sample response (`unitType`, `roomName`, `roomSize`, `roomSizeUnit`, `maxGuests`, `availableRooms`, `occupancyPlans`)?
2. **`bookingAcceptance`**: What are all possible values? Sample shows `"instant"`, and API #6 mentions `"review_request"`. Are there any others?
3. **Multi-Unit Selection**: Can a customer select multiple *different* `unitId`s in one booking (e.g. 2x Deluxe Room + 1x Suite), or only multiple rooms of a single `unitId`?

---

## 5. `POST /api/bookings/calculate-stay` & `GET /api/auth/customer/saved-details`
1. **Coupons**:
   - In `POST /api/bookings/calculate-stay`, if an invalid or expired `couponCode` is sent, does it return `400` with an error message or `200` with `discountAmount: 0` and a `couponError` field?
   - Is there a `GET /api/coupons` or similar endpoint to list available coupons for stays?
2. **Saved Guest Details (`GET /api/auth/customer/saved-details`)**:
   - If the user has not saved details yet, does it return `200` with `savedDetails: null` or `404`?

---

## 6. `POST /api/bookings/stay`
1. **Payment Flow (Razorpay / UPI)**:
   - Does `POST /api/bookings/stay` create the booking *before* payment, or *after* Razorpay/UPI payment?
   - If before payment, is there a separate payment-order / payment-verification endpoint (e.g. `POST /api/bookings/:bookingId/verify-payment`)?
   - What are all valid `paymentMethod` enum values (e.g., `"UPI"`, `"CARD"`, `"NETBANKING"`, `"PAY_AT_PROPERTY"`)?
2. **`purpose` Enum**: Sample shows `"leisure"`. What are all valid `purpose` values (e.g. `"leisure"`, `"business"`)?
3. **Additional UI Fields**: The current `StayGuestDetailsScreen` has a **Check-in Time Window** selector (`_checkInTime`) and **Special Requests / Notes** (`_notesCtrl`). Does `POST /api/bookings/stay` accept `checkInTime` or `specialRequests` / `notes` in the request body?
4. **Full Response Schema**: Could you share the exact JSON response for `201 Created` of `POST /api/bookings/stay` (including exact field names for `bookingId`, `confirmId`, `checkInOtp`, `status`, `bookingApprovalStatus`, etc.)?
