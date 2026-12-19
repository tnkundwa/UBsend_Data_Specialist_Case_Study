# Part 5: Master Data Review & Validation Checks

## Issues Found & Recommended Fixes
1. **Conflicting status mapping (`CBX`, `RDY`):**
   - `RDY` maps to both `DELIVERED` and `READY_AT_PUDO` in `status_mappings.csv`.
   - **Fix:** Confirm the intended `platformStatus` with CityBox/integration engineering, remove the duplicate row, and enforce a unique key on `(carrierCode, rawStatusCode)`.
2. **Missing status mapping (`SWP`, `PU2`):**
   - `377` SwiftPost events arrived with `rawStatusCode = PU2` and no row in `status_mappings.csv`.
   - **Fix:** Confirm `PU2`'s meaning with SwiftPost, add the mapping, and backfill affected invoicing idempotently.
3. **Duplicate service SLA (`NRD-HOME`):**
   - `services.csv` contains two rows for `NRD-HOME` (both `€7.90`, but `deliverySlaDays` = `2` and `3`), which causes non-deterministic SLA joins.
   - **Fix:** Confirm the canonical SLA with Ops/Commercial, retire the duplicate row, and enforce uniqueness on `(carrierCode, serviceCode)`.
4. **Active legacy service (`OLD-STD`):**
   - `OLD-STD` (`3` days, `€6.00`) exists in `services.csv` with `0` shipments in the two-week extract.
   - **Fix:** Confirm whether it is still contracted; if retired, mark it inactive with an end date.
5. **Missing PUDO foreign keys (`9` shipments):**
   - `CBX-LOCK` (`4` missing) and `CBX-PUDO` (`5` missing) reference `pudoLocationId` values absent from `pudo_locations.csv`.
   - **Fix:** Backfill from the carrier PUDO feed and validate `pudoLocationId` at booking/ingestion time.

## Clean Baseline
- `carriers.csv` and `customers.csv` returned `0` duplicate primary keys.

## Scheduled Validation Checks (`sql/05_master_data_checks.sql`)
Run daily (and in CI on any master-data PR):
1. Fail if any `(carrierCode, rawStatusCode)` in `status_mappings.csv` has `COUNT(*) > 1` or a NULL `platformStatus`.
2. Fail if any `carrierCode` or `customerId` is duplicated in `carriers.csv` / `customers.csv`.
3. Fail if any `(carrierCode, serviceCode)` in `services.csv` has duplicate rows or conflicting SLA/price values.
4. Warn on active services with `0` shipments over the trailing 14 days.
5. Fail if non-blank `shipments.pudoLocationId` is missing from `pudo_locations.csv`.
6. Fail/alert if `scan_events` introduces a `(carrierCode, rawStatusCode)` absent from `status_mappings.csv`.