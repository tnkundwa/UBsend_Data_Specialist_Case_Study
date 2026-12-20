# Part 3: Root Cause Analysis

## 1. Finance — Why is SwiftPost (SWP) Week 46 invoiced volume low?

**Finding:** The evidence points to a SwiftPost status-mapping problem rather than a drop in bookings.

**Evidence:**
- In Week 45 (week of `2026-11-02`), 139 of 274 booked parcels had a mapped `PICKED_UP` scan. Their booking value was €1,505.10 out of €2,931.60.
- In Week 46 (week of `2026-11-09`), bookings remained high at 292 parcels worth €3,096.30, but none had a mapped `PICKED_UP` status.
- Across the extract, 428 SwiftPost parcels had no mapped `PICKED_UP` status. Their total booking value was €4,531.20.
- Of these 428 parcels, 377 had an unmapped `PU2` event.
- The daily event breakdown shows the change starting on `2026-11-06`: 5 mapped pickup events and 33 unmapped events. From `2026-11-07` onward, there were no mapped pickup events, while unmapped events continued.

**Is it still happening?** Yes. The issue is visible through the end of the extract on `2026-11-16`.

**Confidence and next steps:** High confidence that status mapping is a major issue. Confirm with SwiftPost what `PU2` means and whether it represents parcel pickup. Investigate the remaining 51 parcels without a mapped pickup or `PU2` event. If `PU2` represents pickup, correct the mapping and check whether affected invoices can be safely backfilled without creating duplicate charges.

## 2. Customer Service — Nordic Home Store (C-1003) and EuroLink (ELX)

**Finding:** EuroLink's polling integration experienced authentication errors, which likely contributed to delayed or missing tracking updates.

**Evidence:**
- The application logs contain 239 error lines from `eurolink-integration`: 84 on `2026-11-10` and 155 on `2026-11-11`.
- The error message was `Polling EuroLink tracking API failed: 401 Unauthorized`.
- Nordic Home Store continued booking parcels during this period, with 11–21 bookings per day across the dates shown. This does not suggest a booking drop.
- EuroLink's overall event ingestion lag had a median of 3.6 minutes but a p95 of 104.31 minutes, showing that some events took considerably longer to arrive.

**Is it still happening?** The logs shown contain these authentication errors on 10 and 11 November, but there is not enough evidence to confirm that the customer tracking issue was fully resolved afterwards.

**Confidence and next steps:** Medium–high confidence that the integration experienced an authentication problem. Identify Nordic Home Store's parcels whose last scan occurred around 10–11 November, then check whether their tracking later resumed. Confirm whether EuroLink credentials or tokens expired or were changed.

## 3. Secondary findings — timestamp and database errors

- **CityBox:** 1,807 of 1,809 events have `receivedAt` earlier than `eventTime`. The median difference is -52.1 minutes. This makes ingestion-lag measurements for CityBox unreliable until the timestamp issue is investigated.
- **Epoch timestamps:** Nine events across CityBox (2), EuroLink (2) and NordParcel (5) have event dates in 1970. These should be checked with the respective carrier feeds.
- **Tracking service:** The logs also contain a MongoDB duplicate-key error (`E11000`) when updating parcel status. Its impact has not yet been established, so it needs further investigation before linking it to missing tracking updates.