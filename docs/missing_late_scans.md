# Part 2: Missing and Late Scans

## How I checked delivery progress

I used the delivery SLA values in `master_data/services.csv` and the extract cutoff of 16 November 2026.

For this initial check, I used the following rules:
- A parcel with a `PICKED_UP` scan and a `DELIVERED` scan is marked as delivered.
- A parcel without a mapped `PICKED_UP` scan is marked as having no mapped pickup.
- A parcel with a pickup scan that has not been delivered is checked against its service delivery SLA.
- If it has passed its SLA, it is marked as overdue or missing.
- If it is still within its SLA, it is marked as in transit or within SLA.

This is an initial check of pickup and delivery events. It does not verify that every intermediate tracking event is present.

## SLA assumption

The service SLA values were taken from the services master-data file.

I found two different SLA values for `NRD-HOME` (2 and 3 days). For this analysis, I used 3 days as a temporary assumption. This needs to be corrected in the master data.

## Main findings

The parcel breakdown showed that some parcels had not received a mapped pickup event, while others had passed their delivery SLA without a delivery scan.

SwiftPost had particularly high numbers of parcels without a mapped pickup:
- `SWP-EXP`: 208 parcels
- `SWP-STD`: 220 parcels

However, Part 1 identified 377 SwiftPost events with the unmapped status code `PU2`. Some of these parcels may already have been picked up, so these figures need further investigation before concluding that they were never handed over.

Other carriers also had parcels classified as overdue or missing. These should be investigated individually rather than assuming that all of them have lost tracking updates.

## Event ingestion delays

I compared `eventTime` and `receivedAt` to see how long events took to reach UBsend.

| Carrier | Median delay | 95th percentile |
| --- | --- | --- |
| CityBox | -52.1 min | -45.8 min |
| EuroLink | 3.6 min | 104.31 min |
| NordParcel | 2.3 min | 3.97 min |
| SwiftPost | 5.2 min | 9.57 min |

CityBox has inconsistent timestamps, with 1,807 events received before their reported event time. Its delay measurements cannot currently be trusted.

EuroLink has a relatively low median delay, but some events take much longer to reach UBsend.

## What I would investigate next

I would first confirm what SwiftPost's `PU2` status represents and whether it should be mapped to `PICKED_UP`.

I would also investigate the CityBox timestamp issue and look into EuroLink's longer event delays.

For parcels classified as overdue or missing, I would check their last recorded scan before deciding whether the issue is a carrier delay or missing tracking information.