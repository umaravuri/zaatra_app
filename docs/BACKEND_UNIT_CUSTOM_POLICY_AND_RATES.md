# Backend Request: Custom Rate Plan, Cancellation Policy & Child Rates (`POST /api/hosts/properties/units`)

## Current Behavior (`Zaatra_Backend-main`)
In `src/controllers/hostMobile.controller.js` (`addPropertyUnit`, lines 1676–1681):
- `cancellationPolicy` only saves `{ cancelWithin24hFeeWaived, cancelFreeBefore18hArrival }` (booleans).
- `childRates` only saves `{ childrenStayFree }` (boolean).
- `pricing` only saves `{ basePrice, currency, couponCode }` without per-guest-count custom rate overrides.

---

## Required Changes
1. **`cancellationPolicy.customText` (String, optional):**
   - Persist `cancellationPolicy.customText` in `Property.model.js` and `addPropertyUnit` when provided by the host.
2. **`childRates.customText` (String, optional):**
   - Persist `childRates.customText` in `Property.model.js` and `addPropertyUnit` when provided by the host.
3. **`pricing.customOccupancyRates` (Array/Map, optional):**
   - Accept optional per-guest-count rates (e.g. `[{ guests: 1, price: 1800 }, ...]`) when the host edits individual guest prices in **Standard rate plan**.
