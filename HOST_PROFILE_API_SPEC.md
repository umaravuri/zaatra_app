# Host Profile Screen — Updates & Backend API Specification

**Frontend File:** `lib/views/screens/host_updated/host_profile_screen.dart`

---

## 1. Summary of Recent Frontend Updates

1. **Personal Information (`HostPersonalInfoScreen`):**
   - Displays **read-only** fields for **Name**, **Mobile Number**, and **Email**, with an **Edit** button at the bottom.
   - Tapping **Edit** opens a slide-up bottom sheet (`showModalBottomSheet`) with labeled fields and client-side validation:
     - **Name:** Letters and spaces only, max `30` characters.
     - **Mobile Number:** `10`-digit Indian mobile number starting with `6`, `7`, `8`, or `9` (`^[6-9]\d{9}$`).
     - **Email:** Standard email format validation.
   - **OTP Verification on Mobile Number Change:** If the host changes their mobile number, tapping **Save Changes** navigates to `OtpVerificationScreen(isPhoneUpdateFlow: true)` and only saves the profile after OTP verification succeeds.
2. **Manage Listings:**
   - Navigates directly to the **Manage Listings** tab/screen.
3. **Finance & Bank Account (`HostBankAccountsScreen`):**
   - Lists existing bank accounts with **Edit** (amber pen icon) and **Remove** (red dustbin icon) actions.
   - **Add Bank Account** (and **Edit**) opens a slide-up bottom sheet with labeled fields and input limits:
     - **IFSC Code:** Max `11` alphanumeric characters (`[a-zA-Z0-9]`).
     - **Account Holder Name:** Max `30` alphabets/spaces (`[a-zA-Z ]`).
     - **Account Number:** Max `22` digits.
     - **Branch:** Max `30` alphabets/spaces (`[a-zA-Z ]`).
4. **Notification Preferences Removed:**
   - Removed the **Notification Preferences** menu item and `HostNotificationPrefsScreen` from Host Profile.

---

## 2. Required Backend Support

### A. Personal Information & Mobile Number Update
1. **`GET /api/hosts/profile`** *(Already Integrated)*
   - Return `{ success: true, profile: { name, phone, email, hostSince } }`.
2. **`PUT /api/hosts/profile`** *(Already Integrated — Needs Phone & Avatar Update Support)*
   - **Request Body:** `{ "name": "Manohar Reddy", "phone": "9876543210", "email": "manohar@example.com", "avatar": "/uploads/profiles/manohar.jpg" }`
   - **Backend Requirements:**
     - Accept optional `phone` update (and verify uniqueness so two hosts cannot claim the same phone number).
     - Accept optional `avatar` URL/path update (including `""` to remove the profile photo).
     - Validate `name` (letters/spaces, `<= 30`), `phone` (`^[6-9]\d{9}$`), and `email`.
3. **`POST /api/hosts/profile/avatar`** *(New Endpoint Needed — Upload / Edit Profile Photo)*
   - **Content-Type:** `multipart/form-data`
   - **Field:** `avatar` (image file: `.jpg`, `.jpeg`, `.png`, `.webp`)
   - **Response (`200 OK`):**
     ```json
     {
       "success": true,
       "avatar": "/uploads/profiles/host_101.jpg",
       "message": "Profile photo updated"
     }
     ```
4. **OTP for Phone Update:**
   - Ensure `/api/auth/send-otp` and `/api/auth/verify-otp` support `isPhoneUpdateFlow: true` (sending OTP to the new `+91<phone>` without logging the user out).

---

### B. Finance & Bank Accounts (New Endpoints Needed)
Currently `HostBankAccountsScreen` uses local state and needs the following endpoints:

1. **List Bank Accounts:** `GET /api/hosts/bank-accounts`
   - **Response (`200 OK`):**
     ```json
     {
       "success": true,
       "accounts": [
         {
           "id": "BA-101",
           "ifsc": "HDFC0001234",
           "name": "Manohar Reddy",
           "accountNumber": "50100234567890",
           "branch": "Madhapur, Hyderabad"
         }
       ]
     }
     ```
2. **Add Bank Account:** `POST /api/hosts/bank-accounts`
   - **Request Body:** `{ "ifsc": "HDFC0001234", "name": "Manohar Reddy", "accountNumber": "50100234567890", "branch": "Madhapur, Hyderabad" }`
   - **Validation:** `ifsc` (11 alphanumeric), `name` (<= 30 alphabets), `accountNumber` (<= 22 digits), `branch` (<= 30 alphabets).
3. **Edit Bank Account:** `PUT /api/hosts/bank-accounts/:id`
   - **Request Body:** Same fields as `POST`.
4. **Remove Bank Account:** `DELETE /api/hosts/bank-accounts/:id`
   - **Response (`200 OK`):** `{ "success": true, "message": "Bank account removed" }`
