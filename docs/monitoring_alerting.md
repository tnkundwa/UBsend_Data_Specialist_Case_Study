# Part 4: Monitoring, Alerting & Operational Dashboard

## Alert Rules Summary
| # | Rule | Window | Threshold | Receiver | False-Alarm Guard |
|---|------|--------|-----------|----------|-------------------|
| 1 | Carrier Integration Auth/Polling Outage | 30m (eval 5m) | `err_count >= 10` | Cloud / IT Ops On-Call + Integration Eng | Scoped to `-integration` / `-webhook` roles; ignores severity 2 warnings |
| 2 | Unmapped Carrier Status Spike | 1h (eval 15m) | `>= 10` events & `>= 5` parcels | Integration Eng + Data Eng (CC: Finance Ops) | Grouped by `(carrier, rawCode)`; ignores single-parcel retries |
| 3 | Ingestion Lag & Clock Inversion | 1h (eval 15m) | `p95 > 60m` or `> 25%` inverted | Cloud / IT Ops On-Call | Minimum `n >= 30` events per carrier/source |
| 4 | Pickup-to-Booking Conversion Drop | 6h (eval 1h) | `pickup_ratio < 0.35` | Finance Ops + Data Eng | Volume floor `booked >= 25`; ticket overnight, page 07:00–21:00 |

## Note on Night Hours & Weekends
Overnight hours (00:00–05:00 UTC) still carry active scan traffic, so hard-muting night alerts would hide real outages. Volume floors (`n >= 30`, `booked >= 25`) prevent low-traffic false alarms instead.

## Operations Dashboard Sketch
1. **Invoicing Conversion (Bookings vs. `PICKED_UP` by carrier/day)** — *Are pickups triggering invoices normally?*
2. **Unmapped Status Codes** — *Which raw carrier codes are landing with `status = NULL`?*
3. **Ingestion Lag & Clock Skew (`p50`/`p95` + `% inverted`)** — *Is carrier latency spiking or is a clock offset?*
4. **Integration Health (`app_logs` `severityLevel >= 3`)** — *Which connector is returning `401` / `E11000` / timeouts?*
5. **Silent Active Parcels (`C-1003` & top accounts)** — *Which key customers have parcels stuck without updates past SLA?*