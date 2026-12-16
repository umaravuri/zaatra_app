# Customer Wishlist — Backend API Specification

**Frontend Service:** `lib/services/wishlist_service.dart`  
**Wishlist Screen:** `lib/views/screens/customer/customer-common/my_wishlist_screen.dart`

---

## 1. Flow Overview
1. When a Customer taps the **heart icon** on any property card or detail screen (**Customer Dashboard**, **Stay**, or **Event**):
   - If not wishlisted → calls `POST /api/customer/wishlist` to save it.
   - If already wishlisted → calls `DELETE /api/customer/wishlist/:propertyId` to remove it.
2. When the Customer opens the **Wishlist** tab on Customer Home (`MyWishlistScreen`):
   - Calls `GET /api/customer/wishlist` and displays all saved Stay & Event properties.

---

## 2. Required Backend Endpoints

### A. Get Customer Wishlist
`GET /api/customer/wishlist`
- **Headers:** `Authorization: Bearer <CUSTOMER_JWT>`
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "wishlist": [
      {
        "propertyId": "PROP-101",
        "moduleType": "stay",
        "title": "Sun Set Beach Villa",
        "location": "Jubilee Hills, Hyderabad",
        "price": 4500,
        "rating": 4.8,
        "image": "https://..."
      }
    ]
  }
  ```

### B. Add Property to Wishlist
`POST /api/customer/wishlist`
- **Headers:** `Authorization: Bearer <CUSTOMER_JWT>`
- **Request Body:**
  ```json
  {
    "propertyId": "PROP-101",
    "moduleType": "stay"
  }
  ```
- **Response (`200 OK` / `201 Created`):**
  ```json
  {
    "success": true,
    "message": "Added to wishlist"
  }
  ```

### C. Remove Property from Wishlist
`DELETE /api/customer/wishlist/:propertyId`
- **Headers:** `Authorization: Bearer <CUSTOMER_JWT>`
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Removed from wishlist"
  }
  ```
