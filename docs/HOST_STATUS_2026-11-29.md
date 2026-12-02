# Zaatra Host frontend status — 29 November 2026

**30 November update:** The project owner verified the new-host stay registration flow and database persistence. Manage Listings now loads full details, edits property fields and adds units to an existing listing. See the [Phase 6 report](HOST_PHASE_6_2026-11-30.md) for the current scope, verification and outstanding backend dependencies. The figures below are the historical 29 November baseline.

**19 of 24 onboarding, registration and dashboard operations are wired for their applicable session and property context. Four have known frontend defects and one has no active Host screen integration.** A new host still cannot reliably complete the journey from OTP to a listed property. The first wizard save is the critical dependency for almost every subsequent operation.

## Counting method

The original “host step 1 and step 2” Word guide contains 21 labeled operations across four sections (9 general, 4 stay, 5 event, 3 registration). This report adds the latest guide’s 3 mobile auth operations to reconcile the requested 24. It counts an operation as wired when the screen or flow invokes the appropriate service. This is a source-code measure. Live Android and web acceptance is outstanding.

The 24 entries use **20 distinct canonical method/path pairs**. Metadata appears in three sections, unit photos in two and inventory in two. This gives **15 wired, 4 partial and 1 service-only** at the distinct-route level. Stay and event create have separate canonical paths even though the backend also accepts event creation on the unified route. Shortcut URLs do not add operations. Phase 6 status changes and the wider dashboard modules have separate counts below.

## Core contract inventory

Paths below start after `/api`. In this table `P` stands for `/hosts/properties`.

| # | Method and route | Host flow | Frontend status |
|---|---|---|---|
| 1 | POST /auth/mobile/login-init | Request or resend OTP | Wired through the shared login flow |
| 2 | POST /auth/mobile/verify-otp | Verify phone | Wired. Verified phone context is passed to role selection |
| 3 | POST /auth/mobile/select-role | Host role gate and post-registration Go Home | Wired. New-host entry and existing-host token handling are distinct |
| 4 | GET /hosts/dashboard | Dashboard and period selection | Wired. The service also recognizes the home alias |
| 5 | GET P/metadata | Property wizard choices | Wired. Existing choice lists and typed metadata share the reader |
| 6 | POST P/wizard/step | Progressive property saves | Partial. First screen sends step 2, navigates before completion and updates a different draft reference when the ID arrives. With no token, the service can return local success |
| 7 | POST P/metadata/facilities | Add facility dialog | Partial. The screen adds and selects the facility after the await even when the service reports failure |
| 8 | POST P/metadata/languages | Add language dialog | Partial. The screen adds the language locally without checking the result |
| 9 | POST P/upload-photos | Property gallery | Service only. No active Host caller or wizard step 14 attachment found. Unit uploads serve a different purpose |
| 10 | GET P/wizard/draft | Resume from dashboard or Add property | Partial. Dashboard checks hasActiveDraft while the guide returns hasDraft. Resume does not reliably route by milestone |
| 11 | POST P/publish | Publish a pending listing | Wired through Manage Listings using propertyId and a subsequent list refresh |
| 12 | GET P | List owned properties | Wired through Manage Listings |
| 13 | POST P/units/calculate-pricing | Stay price and earnings | Wired for authenticated hosts. Handles stale quote responses |
| 14 | POST P/units/upload-photos | Stay photos | Wired. Returned paths feed the room payload |
| 15 | POST P/units | Save stay unit | Wired. Checks the server unit ID and handles ambiguous creation |
| 16 | GET P/:id/units | Stay inventory and milestones | Wired. Both hubs share inventory parsing, loading, retry and refresh behavior |
| 17 | GET P/metadata | Event controls | Wired through typed event metadata. Some form choices remain local |
| 18 | POST P/units/calculate-event-pricing | Event pricing and rate plans | Wired for authenticated hosts |
| 19 | POST P/units/upload-photos | Venue and event-room photos | Wired through the shared multipart upload |
| 20 | POST P/units/event | Save event unit | Wired. Uses the event payload and checks the server ID. Mixed-property staging acceptance remains open |
| 21 | GET P/:id/units | Event and mixed inventory | Wired through the same inventory reader. Cards use their own unit IDs |
| 22 | GET P/metadata | Registration reference data | Wired. Business types and representative designations are read by the verification screen |
| 23 | POST P/step3 | Individual or business ownership, invoicing, GST and guest pay | Wired. The screen waits for confirmation for the active property |
| 24 | POST P/registration/complete | Launch Now or Open Later | Wired. Checks the property ID and returned status. New-host Go Home then obtains the Host session |

## Screens and data ownership

The Host directory contains **50 production screen/view Dart files**, one developer gallery, one barrel export and four widget files. The previous status report counted 49 production screens. Manage Listings accounts for the additional view. The workbook’s Host_module-analysis sheet has 67 worksheet rows including the header, blank or continuation rows, shared authorization, legacy Host entry and the gallery. Workbook rows, Figma frames and production Dart files therefore answer different questions. Multiple Figma states can share a Flutter view.

| Area | What the app does today | What remains |
|---|---|---|
| Dashboard | Reads period-specific summaries. Initial display state includes zero counts, chart values and an avatar fallback | Verify real empty, populated and failed responses on device |
| Property setup | Collects category, location, facilities, policies and room setup into HostUpdatedPropertyDraft | Make server saves authoritative, propagate the first ID, attach property photos, correct resume and preserve input on failure |
| Both property hubs | Read units, property name and three milestones for an authenticated property. Unsaved form input remains separate from inventory | Exercise authenticated and new-host entry, reload and mixed inventories on staging |
| Stay and event units | Price, upload and create through domain services. Server identifiers identify confirmed units. Local drafts preserve intermediate inputs | Verify pre-JWT access across the full flow, network interruption and accepted payloads for both unit types |
| Registration | Collects alternate billing address, ownership, GST and payment choice. Open Later and Launch Now share registration completion | Verify a genuinely new host from OTP through completion, dashboard token issuance and re-entry |
| Manage Listings | Dashboard Property and profile Manage Listings open the list. Expanding a property reads inventory details. Publish, pause and reactivate refresh the list | Confirm pause/reactivate transitions in staging. Full editable detail and unit deletion remain open |
| Operational screens | Booking, availability, rate, message and profile screens call HostApiService methods. Several also have fixture branches. The default useStaticData flag is false | Reconcile these routes against their own backend contracts and verify authorization, errors and server state. Payment, OTP and real-time delivery need dedicated acceptance |

Local form fields, UI labels and temporary selection state are expected. The dangerous cases are where a UI reports a save without backend confirmation. In addition to the wizard fallback, the property-photo service can report a positive count with an empty path list before JWT issuance. Fix those branches before using UI progression as evidence of successful registration.

## APIs outside the 24

| Area | Additional screen-wired method/path pairs | Scope |
|---|---:|---|
| Bookings | 7 | List, details, collect payment, verify OTP, customer review, cancel and create offline booking |
| Availability and rates | 6 | Read availability, block, unblock, set timings, read rates and update rates |
| Messaging | 5 | Conversation list, conversation detail, send, respond to a request and counter-offer |
| Profile and notifications | 4 | Read/update profile and read/update notification preferences |
| Listing status | 1 | PATCH /properties/:id/status for pause/reactivate. Publish and property list are already counted in the core inventory |

These **23 additional method/path pairs** have identifiable frontend callers. This yields **43 distinct method/path pairs in the audited scope**: 38 wired, 4 partial and 1 service-only. The 22 booking, availability, messaging and profile pairs were traced in source. Their presence does not establish backend deployment or successful live execution. WebSocket events, aliases, legacy service methods and unrelated shared auth routes are excluded.

Two further management routes fall outside that 43. GET /properties/:id exists in HostService with no current Manage Listings caller. PUT /properties/:id exists as a general update helper. The documented units update replaces the entire array. Inventory cards omit editable data, so they cannot safely supply this payload. Before enabling edit or delete, verify a lossless read/write representation and how concurrent changes are protected. A documented property-deletion contract was not established.

## Verification and release state

The current full Host suite ran with `flutter test --no-pub test/host`: **58 passed and 3 failed out of 61**. The failures are in host_static_flows_test.dart: seeded April 2026 availability, blocking/unblocking a day, and updating rates over a range. These are fixture-backed failures. Their cause requires investigation before treating them as backend or production defects.

Automated coverage includes inventory parsing, stay and event pricing, creation, registration and listing status requests. The earlier focused listing and smoke run passed 8 tests, and the scoped listing analyzer passed. Those tests overlap the full suite. Repository-wide analysis, an end-to-end new-host registration, Android/web staging acceptance, and Ride/Driver regression sign-off are outstanding. No live requests or data mutations were made for this report.

The audited checkout is main at bc8f47e with uncommitted tracked changes and untracked implementation/test files. The working tree also contains changes in shared chat and Customer modules. The totals describe this checkout, not a committed release or deployed build.

## Recommended delivery order

1. Repair the first wizard save and pre-JWT identity handling. Use the verified onboarding context, await the confirmed step 1 response, carry the same propertyId forward and keep the user on the current screen after failure.
2. Wire property-level photos and step 14, check facility/language mutation results, and resume the correct milestone using hasDraft. Cover each failure with a focused regression test.
3. Resolve the three availability/rates test failures. Then run registered and new hosts on staging for stay-only, event-only and mixed properties on Android and web, including Open Later, later publication and interrupted requests.
4. Verify the full listing-detail and safe-edit contract before enabling unit replacement. Review Host changes separately from concurrent chat and Customer changes before committing.
