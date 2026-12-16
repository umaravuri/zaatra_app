# Host Notifications Screen — UI & Backend API Specification

**Frontend File:** `lib/views/screens/host_updated/host_notifications_screen.dart`

---

## 1. Screen Details & UI Behavior

- **Header:** Back button + `Notifications` title + **Mark all as read** action (visible when any notification is unread).
- **Filter Tabs:** `ALL`, `Unread`, `Read`.
- **Notification Card:**
  - Leading circular icon (`booking`, `payment`, `review`, `system`).
  - Highlighted icon background for unread items (`read == false`), muted grey for read items (`read == true`).
  - Title, short body preview, and timestamp (`time`).
- **Tap Behavior:**
  1. Marks the tapped notification as read (`read = true`) and calls the backend mark-read endpoint.
  2. Opens a **slide-up bottom sheet** (`showModalBottomSheet`) displaying the full notification icon, title, timestamp, complete body/details, and a **Close** button.

---

## 2. Required Backend APIs

### A. Fetch Host Notifications
`GET /api/hosts/notifications`
- **Headers:** `Authorization: Bearer <HOST_JWT>`
- **Query Params (optional):** `filter=all|unread|read`
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "unreadCount": 3,
    "notifications": [
      {
        "id": "NOTIF-101",
        "type": "booking",
        "title": "New Booking Confirmed",
        "body": "Suresh Reddy booked Main Hall 1 for 15 Sep 2026.",
        "time": "2 mins ago",
        "read": false,
        "createdAt": "2026-12-11T12:45:00.000Z"
      }
    ]
  }
  ```

### B. Mark Single Notification as Read
`PATCH /api/hosts/notifications/:id/read` *(or `POST`)*
- **Headers:** `Authorization: Bearer <HOST_JWT>`
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "Notification marked as read"
  }
  ```

### C. Mark All Notifications as Read
`PATCH /api/hosts/notifications/read-all` *(or `POST`)*
- **Headers:** `Authorization: Bearer <HOST_JWT>`
- **Response (`200 OK`):**
  ```json
  {
    "success": true,
    "message": "All notifications marked as read"
  }
  ```

### D. Real-Time Push (Optional Socket.IO)
- Emit `host:notification` to `user:<hostId>` with the new notification object so the unread badge on `HostDashboardScreen` updates live.
