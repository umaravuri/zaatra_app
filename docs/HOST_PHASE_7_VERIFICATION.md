# Host Phase 7 verification

## Contract alignment

Pending properties are shown as Pending Admin Verification and cannot be published by a Host from Manage Listings. Listed and inactive properties retain pause and reactivate actions with response validation and refresh. Registration completion uses the returned status for both launch modes.

Step 3 sends online_zaatra or direct_cards. Existing drafts containing zaatra_payments are mapped to online_zaatra at submission. Event creation uses unitName, eventPricing, top-level policies, and the backend's hallDimensions and capacity fields.

## Open backend dependencies

- The inspected backend accepts pre-JWT identity without verifying OTP ownership and lacks ownership checks on property management routes. Backend enforcement and deployed environment parity remain release gates.
- Completion currently returns pending for both Launch Now and Open Later. Admin approval reportedly lists pending properties. Product and backend must specify how Open Later remains offline after approval.
- There are no individual unit mutation endpoints or conditional full-array writes. Unit edits and deletion remain disabled. Property deletion remains disabled pending ownership and booking protections.
- GET /api/hosts/availability, date blocking, slot timings and rate override routes are absent in the inspected backend. Host availability, block dates, date detail, slot timings and rates screens require documented APIs and error handling against the deployed service. No new API contract is assumed.
- Event policy keys are clarified, but canonical values for every UI option have not been documented. The current serializer preserves the selected labels as values. Backend confirmation and live round-trip verification are required.
- The full property update preflight does not protect against a concurrent change between GET and PUT.

## Staging and device status

The backend developer could not confirm the deployed staging URL. The earlier supplied tunnel URL has not been confirmed as approved non-production or paired with safe test fixtures. Do not create bookings, properties, uploads or payment operations there until the environment is confirmed. Flutter detected an Android device and Chrome, but also reported an ADB wireless-device parsing warning. Live Android and web onboarding, resume, mixed inventory, both completion choices, edits and network recovery remain unverified.

The project owner previously reported a successful manual stay onboarding and database persistence. That report does not establish current deployed parity or the event and management scenarios.

## Automated verification

All nine Host test files passed in three sequential batches on the current worktree: 20 static-flow tests, 32 listing, inventory, event, registration and stay-unit tests, and 30 onboarding, smoke and validator tests. HTTP-dependent tests use mock clients. The three earlier availability/rates fixture failures were caused by a date key omitting the year. The corrected fixture key passed the static-flow suite.

Host Flutter analysis completed with 12 findings and no errors. The findings comprise unused variables and style notices in existing Host screens. No dedicated Ride or Driver test files were present under test/. No live backend requests, Android or web acceptance, or Ride/Driver runtime regression checks were performed.
