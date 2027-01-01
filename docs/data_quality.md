# Part 1: First Look and Data Quality

> Note: Queries in this submission run directly against the raw CSV/JSONL files for self-contained verification. `db/ubsend.duckdb` was retained as an early scratch file. For a more reusable implementation, I would stage the data into database tables and create views for repeated transformations, avoiding unnecessary parsing of the raw files.

## Initial checks

I used DuckDB to check the supplied shipment, scan event and application log files. The checks covered record counts, duplicate identifiers, missing information, status mappings and timestamps.

The main files contained:
- Shipments: 2,600 records
- Scan events: 10,347 records
- Application logs: 3,081 records

The shipment parcel IDs and tracking numbers were unique. Scan event document IDs were also unique. No missing parcel IDs, tracking numbers or customer IDs were found.

These checks cover duplicate identifiers, but do not rule out duplicate business events.

## Issues found

1. **Unmapped SwiftPost status – High**
   I found 377 SwiftPost (SWP) scan events with the raw status code `PU2` but no mapped platform status.
   This could affect tracking and potentially invoicing if the status represents a parcel pickup.

2. **CityBox timestamp inconsistencies – High**
   1,807 out of 1,809 CityBox scan events have a received time earlier than the event time reported by the carrier.
   This makes it difficult to reliably measure CityBox tracking update delays. The cause needs further investigation.

3. **Missing PUDO references – Medium**
   Nine shipments refer to PUDO locations that are missing from the PUDO master-data file:
   - 4 CBX-LOCK shipments
   - 5 CBX-PUDO shipments
   This could affect the display of parcel collection locations.

4. **Unusual event dates – Low**
   Nineteen events have timestamps outside the extract period, and nine have dates in 1970.
   These records should be investigated before being used in reporting.

## What I would investigate next

I would first confirm with SwiftPost what `PU2` represents and whether it should be mapped to `PICKED_UP`.

I would also investigate the CityBox timestamp inconsistencies with the integration team and check the missing PUDO references against the carrier's location records.

Finally, I would investigate the unusual timestamps and check for duplicate business events, rather than relying only on unique document IDs.