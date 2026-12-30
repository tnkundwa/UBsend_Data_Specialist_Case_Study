These alert rules were tested as historical replays in Azure Data Explorer using the UBsend extract (app_logs, scan_events, shipments). They have not been deployed to live Azure Monitor / Application Insights (traces, customEvents, customMetrics).

# Part 4: Monitoring and Alerting

## Alert Rules

| # | Alert | Evaluation window | Trigger | Owner |
| --- | --- | --- | --- | --- |
| 1 | Carrier integration errors | 30 minutes, every 5 minutes | 10 or more errors | Cloud / IT Ops and Integration Engineering |
| 2 | Unmapped carrier statuses | 1 hour, every 15 minutes | 10 or more events across at least 5 parcels | Integration and Data Engineering |
| 3 | Ingestion lag or timestamp problems | 1 hour, every 15 minutes | p95 lag above 60 minutes or more than 25% inverted timestamps, with at least 30 events | Cloud / IT Ops |
| 4 | Low pickup-to-booking activity | 6 hours, every hour | Pickup-to-booking ratio below 35%, with at least 25 bookings | Finance Ops and Data Engineering |

## Alert Handling

- Group repeated errors by carrier or integration to avoid unnecessary alerts.
- Do not ignore overnight activity. Use minimum event and booking volumes to reduce alerts caused by low traffic.
- Investigate unmapped statuses with the carrier before changing status mappings.
- Check timestamp quality before relying on ingestion-lag measurements.
- Treat the pickup-to-booking alert as a warning until bookings and pickups are compared using the same parcel cohort.

## Dashboard Sketch

1. **Bookings and pickups:** Compare parcel bookings with mapped pickup events by carrier and day. This helps identify possible invoicing problems.
2. **Unmapped statuses:** Show raw carrier status codes that could not be mapped, grouped by carrier.
3. **Ingestion lag:** Show median and p95 ingestion lag, together with the percentage of inverted timestamps.
4. **Integration errors:** Show error counts by integration and error message, including authentication and database errors.
5. **Parcels without recent updates:** Show parcels from important customers that have not received a tracking update within the expected time.