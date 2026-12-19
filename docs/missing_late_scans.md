# Part 2: Missing and Late Scans

## Definition of "Complete and On Time"
- **Expected flow:**
  - Home delivery: `PICKED_UP` -> `IN_TRANSIT` -> `OUT_FOR_DELIVERY` -> `DELIVERED` (or `EXCEPTION`).
  - PUDO: `PICKED_UP` -> `IN_TRANSIT` -> `READY_AT_PUDO` -> `DELIVERED` (or `RETURNED` / `EXCEPTION`).
- **On-time rule:** Using `master_data/services.csv` (`deliverySlaDays`) and the extract cutoff (`2026-11-16 00:00:00Z`), a parcel with `PICKED_UP` is on time if delivered, or still within its SLA window from `PICKED_UP`.

## Parcel Buckets
1. **Never handed over:** No `PICKED_UP` scan yet (includes unmapped pickup codes like `SWP` `PU2` and parcels never dropped off).
2. **Delivered:** Has a `DELIVERED` scan.
3. **In transit / within SLA:** Has `PICKED_UP`, not yet `DELIVERED`, and age from `PICKED_UP` is within `deliverySlaDays`.
4. **Overdue or missing:** Has `PICKED_UP`, not `DELIVERED`, and elapsed days from `PICKED_UP` exceed `deliverySlaDays`.

## Caveats & Ingestion Lag
- **Master data caveat:** `NRD-HOME` has two conflicting SLA values in `services.csv` (2 and 3 days). The query uses `MAX(deliverySlaDays)` as a temporary deduplication step and flags it for Part 5.
- **Ingestion lag (`receivedAt - eventTime`):**
  - `CBX`: Inverted timestamps (`-52.1 min` median, `1,807` rows where `receivedAt < eventTime`) — do not treat lag numbers as real transit delay until clock/timezone is fixed.
  - `ELX`: Healthy median, long tail (`104.31 min` p95).
  - `NRD` and `SWP`: Healthy lag in the baseline check.