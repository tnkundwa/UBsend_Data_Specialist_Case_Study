# Part 2: Missing and Late Scans

## How I checked delivery progress

I used the delivery SLA values in `master_data/services.csv` and the extract cutoff of 16 November 2026.

For this initial check, I grouped parcels into four categories:
- **Delivered:** A mapped pickup and delivery scan were found.
- **No mapped pickup:** No mapped `PICKED_UP` event was found.
- **In transit or within SLA:** A pickup was found, but no delivery scan was recorded and the SLA had not passed.
- **Overdue or missing:** A pickup was found, but no delivery scan was recorded and the SLA had passed.

This check focuses on pickup and delivery events. It does not verify whether every intermediate tracking event is present.

## SLA assumption

I found conflicting SLA values for `NRD-HOME`: 2 and 3 days.

I temporarily used 3 days for this analysis. The master data needs to be checked and corrected.

## Main findings

The analysis identified parcels without mapped pickup events and parcels that had passed their delivery SLA without a delivery scan.

| Carrier/service | No mapped pickup | Overdue or missing |
| :--- | ---: | ---: |
| CBX-LOCK | 17 | 18 |
| CBX-PUDO | 17 | 15 |
| ELX-EU | 35 | 3 |
| ELX-EXP | 43 | 17 |
| NRD-BIZ | 48 | 50 |
| NRD-HOME | 36 | 38 |
| SWP-EXP | 208 | 0 |
| SWP-STD | 220 | 0 |

SwiftPost had particularly high numbers of parcels without mapped pickup events:
- `SWP-EXP`: 208 parcels
- `SWP-STD`: 220 parcels

However, Part 1 identified 377 SwiftPost events with the unmapped status code `PU2`. Some of these parcels may already have been picked up, so they should not automatically be treated as parcels that were never handed over.

## Event ingestion delays

I compared `eventTime` and `receivedAt` to understand how long carrier events took to reach UBsend.

| Carrier | Median delay | 95th percentile |
| :--- | ---: | ---: |
| CityBox | -52.1 min | -45.8 min |
| EuroLink | 3.6 min | 104.31 min |
| NordParcel | 2.3 min | 3.97 min |
| SwiftPost | 5.2 min | 9.57 min |

CityBox has inconsistent timestamps, with 1,807 events received before their reported event time. Its delay measurements cannot currently be trusted.

EuroLink has a relatively low median delay, but its 95th percentile is much higher, suggesting that some tracking events take considerably longer to reach UBsend.

## What I would investigate next

I would first confirm what SwiftPost's `PU2` status represents and whether it should be mapped to `PICKED_UP`.

I would also investigate the CityBox timestamp issue and look into EuroLink's longer event delays.

For parcels classified as overdue or missing, I would check their last recorded scan before deciding whether the issue is a carrier delay or missing tracking information.

The daily breakdown in the accompanying query uses booking dates, not scan-event dates. It should therefore be interpreted as a breakdown of bookings by their tracking status.