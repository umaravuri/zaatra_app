# Zaatra Host — Backend Clarifications

Please confirm the deployed staging contract and provide sanitized request and response examples where applicable. These questions cover the Flutter onboarding and Manage Listings flows.

## 1. Authorization and ownership

1. Which onboarding endpoints accept a verified phone or host ID before a JWT exists? How does the server establish that the caller owns the verified identity? Please specify the required body/query fields, headers, expiration and replay rules.
2. Do the deployed GET /api/hosts/properties, GET /api/properties/:id, PUT /api/properties/:id, PATCH /api/properties/:id/status and POST /api/hosts/properties/publish enforce Host authentication and property ownership? Please specify expected 401 and 403 responses.
3. Is PATCH /api/properties/:id/status available to Hosts? Which transitions are allowed among draft, pending, listed and inactive? Are pending properties awaiting admin verification eligible for publication?
4. Does registration completion activate the Host account? A manually inspected registered Host appeared inactive. Please clarify the expected user status and login behavior.

## 2. Property and unit management

5. Please provide the current GET /api/properties/:id response schema and confirm that it contains the complete editable configuration for both stay and event units.
6. For PUT /api/properties/:id, which property fields can a Host update, and does omitting units always preserve the complete existing units array? Please include validation rules and examples for category, structured address, facility provisioning, breakfast and children policies, languages, pets and photos.
7. Is there a dedicated API to update or delete an individual stay or event unit? Please provide routes, methods, authentication, payloads, responses and booking restrictions.
8. If updating or deleting a unit requires replacing the full units array, is there a revision, ETag or other conditional-write mechanism that prevents a concurrent change from being lost? Please provide a complete lossless read/write example and conflict response.
9. Is property deletion supported for Hosts in the deployed environment? What happens when a property has current, upcoming or historical bookings? Please provide authorization, restrictions and responses.
10. When a unit creation request times out after reaching the server, how should the client determine whether it succeeded? Is an idempotency key or lookup supported for stay and event creation?
11. Is the creation response guaranteed to contain the server-issued unitId? Can inventory reads immediately after creation temporarily omit the new unit?

## 3. Event and stay data contracts

12. Please confirm the canonical event creation fields where the guides differ, including roomName versus unitName, pricing versus eventPricing, and the nesting of decoration, catering and music policies. Please provide a complete accepted event payload and response.
13. Is listingPurpose always returned for new units and the full property response? How should older inventory cards without listingPurpose be identified?
14. A stay unit was observed with event-specific fields. Are those defaults expected, and which fields should the client treat as authoritative for each listingPurpose?
15. Please clarify which counts, prices and check-in/out timings belong to the property and which belong to individual units. How are property-level values derived when a property has multiple or mixed units?
16. Please confirm the stay and event pricing calculations, including commission, taxes, discounts and the authoritative payable and earnings values. Please provide examples for both pricing endpoints.

## 4. Registration and identity

17. Please confirm the canonical Step 3 values for entityType and paymentMode. The documents contain individual/business and descriptive entity strings, as well as zaatra_payments and online_zaatra.
18. For Open Later, is pending always returned? Can pending also mean admin verification, and how can the app distinguish whether publication is permitted?
19. Please clarify the observed difference between the OTP phone and the stored Host phone. Which normalized value should be used to locate a Host and resume a draft?
20. Is GET /api/hosts/properties/wizard/draft expected to return hasDraft, and are step1Completed, step2Completed, step3Completed and onboardingStep sufficient to resume all stages? Please provide examples for multiple drafts and expired identity.

## 5. Photos

21. Are property and unit photo uploads independent associations? Identical photo paths were observed in both documents. Is that expected? When are uploaded files attached and how should abandoned uploads be handled?
22. For editing property photos, does PUT with images replace the complete array? How should the final image and cover image be cleared, and is upload order preserved?

## 6. Availability and status

23. Is GET /api/hosts/availability deployed? Please provide the exact query parameters, authentication, response and error shapes. The current frontend sends a literal value for year, so the correct year/month contract needs confirmation.
24. Please confirm the availability block/unblock and rate update routes, date and slot formats, conflict handling and timezone. Are these operations available for both stay and event units?

## Evidence and testing

The frontend team has inspected a local backend checkout and the supplied onboarding guides. Local source may differ from the deployed service. No cross-account or destructive API requests were made for this handoff. Please identify the staging base URL and safe test fixtures for verifying ownership, status transitions, edits and booking restrictions. Avoid sharing JWTs, OTPs or customer information in responses.
