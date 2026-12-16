# Customer Profile Screen — Backend API Requirements

## 1. Customer Profile (`GET /api/customer/profile` & `PUT /api/customer/profile`)
- **GET**: Returns `name`, `phone`, `email`, `gender` (`Male` | `Female` | `Other`), `avatar`, `tier` (e.g. `Explorer`), `sinceYear`, `city`, `state`, and stats (`staysCount`, `eventsCount`, `ridesCount`, `rating`).
- **PUT**: Updates `name` (`^[a-zA-Z ]{1,25}$`), `phone` (`^[6-9]\d{9}$`), `email` (`max 25`), `gender`.

## 2. Payment Methods (`GET /api/customer/payment-methods` & `PUT /api/customer/payment-methods/:id`)
- **GET**: Lists customer's saved bank accounts / payment methods.
- **PUT**: Updates an existing bank account:
  - `accountHolderName`: `^[a-zA-Z ]{1,25}$`
  - `accountNumber`: `^\d{1,22}$`
  - `ifscCode`: `^[A-Z]{4}0[A-Z0-9]{6}$`
  - `branchName`: `^[a-zA-Z ]{1,25}$`

## 3. Saved Addresses (`GET /api/customer/saved-addresses` & `PUT /api/customer/saved-addresses/:id`)
- **GET**: Lists customer's saved ride addresses (`id`, `label`, `address`, `latitude`, `longitude`).
- **PUT**: Updates `address`, `latitude`, `longitude` from Google Places Autocomplete.

## 4. My Reviews (`GET /api/customer/reviews`)
- **GET**: Lists reviews submitted by the customer for stays, events, and rides.
