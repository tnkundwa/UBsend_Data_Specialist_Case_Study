# Part 1: First Look and Data Quality

## Initial checks

I loaded the supplied CSV and JSONL files into DuckDB and checked their record counts, identifiers, missing information, status mappings and timestamps.

The main files contained:
- Shipments: 2,600 records
- Scan events: 10,347 records
- Application logs: 3,081 records

The shipment parcel IDs and tracking numbers were unique. The scan event document IDs were also unique. No missing parcel IDs, tracking numbers or customer IDs were found.

## Issues found

1. **SwiftPost status codes are not mapped – High**  
   I found 377 scan events from SwiftPost (SWP) with the raw status code PU2 but no platform status.  
   This could affect tracking and potentially invoicing if these events represent parcel pickups.

2. **CityBox timestamp inconsistencies – High**  
   1,807 out of 1,809 CityBox scan events have a received time earlier than the event time reported by the carrier.  
   This makes it difficult to measure how quickly CityBox sends tracking updates to UBsend. The cause needs further investigation.

3. **Missing PUDO location references – Medium**  
   Nine shipments refer to PUDO locations that are not found in the PUDO master-data file.  
   Four belong to CBX-LOCK and five to CBX-PUDO. This could affect the display of parcel collection locations.

4. **Unusual event dates – Low**  
   There are 19 events with event times outside the extract period and nine events with dates beginning in 1970.  
   These records should be checked before being used in reporting.

## What I would investigate next

I would first check the SwiftPost PU2 status with the carrier and confirm whether it represents a pickup event.

I would also investigate the CityBox timestamp issue with the integration team and check the missing PUDO references against the carrier's location records.

Further checks on parcel delivery flows and master data would be useful before drawing conclusions about overall delivery performance.