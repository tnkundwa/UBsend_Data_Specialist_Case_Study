# UBsend Data Specialist Case – Data Pack

All data is synthetic. Carriers, customers, tracking numbers and locations are made up for this case.
The extract covers **2 November 2026 00:00 to 16 November 2026 00:00 (UTC)**. It was taken at 16 November 00:00 UTC.

## Files

| File | Rows (approx.) | What it is |
|---|---|---|
| `shipments.csv` | 2,600 | One row per booked parcel (the booking made by the customer in UBsend) |
| `scan_events.jsonl` | 10,300 | Carrier scan/tracking events as stored in MongoDB, one JSON document per line |
| `scan_events.csv` | 10,300 | The same events flattened to CSV, if you prefer SQL, KQL or a spreadsheet |
| `app_logs.csv` | 3,100 | Application log lines exported from Application Insights (traces table) |
| `master_data/carriers.csv` | 5 | Carriers |
| `master_data/services.csv` | 10 | Carrier services incl. delivery SLA and price per parcel |
| `master_data/customers.csv` | 8 | Customers |
| `master_data/pudo_locations.csv` | 41 | Pick-up/drop-off points (parcel shops and lockers) |
| `master_data/status_mappings.csv` | 23 | Mapping from each carrier's raw status code to the UBsend platform status |

## shipments.csv

| Field | Meaning |
|---|---|
| parcelId | UBsend parcel id |
| trackingNumber | Carrier tracking number |
| customerId | Customer (see customers.csv) |
| carrierCode, serviceCode | Carrier and service booked |
| bookedAt | When the customer booked the parcel and printed the label (UTC) |
| destinationCountry, destinationPostalCode | Delivery address |
| pudoLocationId | Pick-up point for PUDO services, empty for home delivery |
| weightKg | Parcel weight |
| priceEur | Price invoiced to the customer for this parcel |

## scan_events (jsonl / csv)

| Field | Meaning |
|---|---|
| _id | Document id |
| parcelId, trackingNumber, carrierCode, serviceCode, customerId | Copied from the shipment |
| rawStatusCode | Status code exactly as the carrier sent it |
| status | Platform status after mapping via status_mappings.csv (null/empty if no mapping was found) |
| eventTime | When the carrier says the scan happened (UTC, as delivered by the carrier integration) |
| receivedAt | When the UBsend platform received the event (UTC, platform clock) |
| location.postalCode / postalCode, location.countryCode / countryCode | Where the scan happened |
| source | `webhook` (carrier pushes events) or `api_poll` (UBsend polls the carrier API every 5 minutes) |

## app_logs.csv

| Field | Meaning |
|---|---|
| timestamp | UTC |
| cloud_RoleName | The microservice that wrote the log line |
| severityLevel | 0 Verbose, 1 Information, 2 Warning, 3 Error, 4 Critical |
| message | Log message |
| operation_Id | Correlation id |
| customDimensions | JSON with extra fields |

## How a parcel normally flows

Home delivery: booked → PICKED_UP → IN_TRANSIT (one or more) → OUT_FOR_DELIVERY → DELIVERED

PUDO (parcel shop / locker): booked → PICKED_UP → IN_TRANSIT → READY_AT_PUDO → DELIVERED (collected by the receiver), or RETURNED if not collected

EXCEPTION can occur at any point (e.g. damaged, address problem).

The **first PICKED_UP event triggers invoicing** of the parcel to the customer.

## Loading the data

Use any tool you like. Some free options:
- MongoDB Atlas free tier or a local MongoDB: `mongoimport --file scan_events.jsonl --collection scan_events`
- Azure Data Explorer free cluster (KQL): ingest the CSV files
- DuckDB, SQLite or PostgreSQL (SQL): `SELECT * FROM read_csv_auto('scan_events.csv')` in DuckDB
- Python (pandas), Power BI or Excel
