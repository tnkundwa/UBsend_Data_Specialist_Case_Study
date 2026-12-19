# Part 3: Root Cause Analysis

## 1. Finance — Why is SwiftPost (`SWP`) Week 46 invoiced volume low?
- **Verdict:** Primarily a data/status-mapping bug, not a drop in bookings.
- **Evidence:**
  - In Week 46 (week of `2026-11-09`), SwiftPost bookings stayed strong (`292` parcels, `€3,096.30`), yet `0` parcels had a mapped `PICKED_UP` status (compared to `139` / `274` the prior week).
  - Across the two-week extract, `428` SwiftPost parcels lack `PICKED_UP` (`€4,531.20` in booking value), and `377` of those have an unmapped `rawStatusCode = PU2` event.
  - Starting `2026-11-12`, mapped `PICKED_UP` events dropped to `0`/day while unmapped events spiked (`36`, `25`, `42`, `40`, `3`).
- **Still going on?** Yes—through the end of the extract (`2026-11-16`).
- **Confidence & next check:** **High.** Confirm with SwiftPost that `PU2` represents pickup, check the remaining `51` SWP parcels (`428 - 377`) to see whether they have zero scans or another code, and verify that invoicing can be backfilled once `PU2` is mapped (idempotently on first pickup).

## 2. Customer Service — What happened with Nordic Home Store (`C-1003`) on EuroLink (`ELX`)?
- **Verdict:** A temporary `eurolink-integration` polling outage (`401 Unauthorized`), not a booking drop.
- **Evidence:**
  - `app_logs.csv` shows `239` `severityLevel = 3` (Error) lines from `eurolink-integration` on `2026-11-10` (`84`) and `2026-11-11` (`155`), with the error message: `Polling EuroLink tracking API failed: 401 Unauthorized`.
  - `C-1003` bookings stayed steady (~15–21/day), and later cohorts continued receiving scans (e.g., Nov 14 had `16/16` scanned).
  - `ELX` uses `api_poll` and showed a `104.31 min` p95 ingestion lag.
- **Still going on?** Appears resolved in the logs after `2026-11-11`, though `1` parcel booked on `2026-11-16` has `0` scans yet and `ELX` tail lag is worth monitoring.
- **Confidence & next check:** **Medium–High.** Pull the exact list of `C-1003` `ELX` parcels whose last scan froze during Nov 10–11 and confirm whether any API credentials/tokens rotated or expired.

## 3. Secondary Finding — `CBX` Clock Skew & Epoch Timestamps
- `CBX` has `1,807` events where `receivedAt < eventTime` (median `-52.1 min`), pointing to a timezone or clock-sync issue on the carrier feed.
- `9` events across `CBX` (`2`), `ELX` (`2`), and `NRD` (`5`) landed with `1970-01-01` epoch timestamps, indicating a default/fallback date bug when parsing carrier timestamps.