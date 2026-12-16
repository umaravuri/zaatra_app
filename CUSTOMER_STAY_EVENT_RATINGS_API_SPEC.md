# Backend API Requirements: Customer Stay & Event Ratings

## 1. Overview
The mobile app has a **Rate your stay / Rate your event** bottom sheet (`StayRateSheet`) triggered from:
1. **My Bookings → Completed** (Stay or Event booking card → **Rate Stay** / **Rate Event** button, with `bookingId` and `propertyId`).
2. **City / Property Details** (**Post Your reviews** button, with `propertyId` and optional `bookingId`).

---

## 2. UI Fields Collected by Mobile
| Field | Type | Values / Range | Notes |
| :--- | :--- | :--- | :--- |
| `bookingId` | `string?` | e.g. `"STAY123456789"` | Present when opened from My Bookings |
| `propertyId` | `string?` | e.g. `"PROP-101"` | Target property/venue ID |
| `isEvent` | `boolean` | `true` \| `false` | `true` for Event/Banquet, `false` for Stay |
| `ratings.cleaning` | `number` | `1.0` – `5.0` (0.5 steps) | Category rating |
| `ratings.comfort` | `number` | `1.0` – `5.0` (0.5 steps) | Category rating |
| `ratings.amenities` | `number` | `1.0` – `5.0` (0.5 steps) | Category rating |
| `ratings.location` | `number` | `1.0` – `5.0` (0.5 steps) | Category rating |
| `ratings.staff` | `number` | `1.0` – `5.0` (0.5 steps) | Category rating |
| `ratings.valueForMoney` | `number` | `1.0` – `5.0` (0.5 steps) | Category rating |
| `overallRating` | `number` | `1.0` – `5.0` | Average of the 6 categories (computed on client, can be recomputed/verified on server) |
| `travellerType` | `string` | `"Single"` \| `"Couple"` \| `"Family"` \| `"Friends"` | Selected chip |
| `review` | `string` | Free text (optional or min length) | Written review |

---

## 3. Required Endpoints

### A. Submit Rating for a Completed Booking (Primary)
- **URL:** `POST /api/bookings/:bookingId/rate`
- **Auth:** `Authorization: Bearer <CUSTOMER_JWT>` (Required)
- **Request Body:**
  ```json
  {
    "propertyId": "PROP-101",
    "isEvent": false,
    "ratings": {
      "cleaning": 4.0,
      "comfort": 3.0,
      "amenities": 5.0,
      "location": 5.0,
      "staff": 5.0,
      "valueForMoney": 4.5
    },
    "overallRating": 4.4,
    "travellerType": "Single",
    "review": "Very comfortable stay and smooth check-in."
  }
  ```
- **Success Response (`201 Created` or `200 OK`):**
  ```json
  {
    "success": true,
    "message": "Thank you for your review!",
    "reviewId": "REV-1001",
    "propertyRating": {
      "average": 4.5,
      "reviewsCount": 24
    }
  }
  ```
- **Validation & Business Rules:**
  - Verify the booking exists, belongs to the authenticated customer, and has `status === "completed"`.
  - Prevent duplicate reviews for the same `bookingId` (`409 Conflict`: `{ "success": false, "message": "You have already reviewed this booking." }`).
  - Validate each rating is between `1` and `5`.
  - Recalculate and persist the Property's aggregate `rating` / `reviewsCount` (and optionally category averages).

---

### B. Submit Property Review Without Booking ID (Optional / Public)
- **URL:** `POST /api/properties/:propertyId/reviews`
- **Auth:** `Authorization: Bearer <CUSTOMER_JWT>` (Required)
- **Request Body:** Same as Section 3A (without `bookingId`).
- **Success Response (`201 Created`):** Same as Section 3A.

---

### C. Fetch Property Reviews
- **URL:** `GET /api/properties/:propertyId/reviews`
- **Auth:** Public / `optionalAuth`
- **Query Params:** `?page=1&limit=20`
- **Success Response (`200 OK`):**
  ```json
  {
    "success": true,
    "averageRating": 4.5,
    "reviewsCount": 24,
    "categoryAverages": {
      "cleaning": 4.6,
      "comfort": 4.4,
      "amenities": 4.5,
      "location": 4.7,
      "staff": 4.6,
      "valueForMoney": 4.3
    },
    "reviews": [
      {
        "reviewId": "REV-1001",
        "customerName": "Madhu K",
        "travellerType": "Family",
        "overallRating": 4.5,
        "review": "Very comfortable and clean.",
        "createdAt": "2026-12-12T10:30:00.000Z"
      }
    ]
  }
  ```
