-- Check for conflicting delivery SLAs on the same carrier and service code before SLA buckets.
SELECT serviceCode, carrierCode,
  STRING_AGG(CAST(deliverySlaDays AS VARCHAR), ', ') AS sla_values
FROM read_csv_auto('./master_data/services.csv')
GROUP BY 1, 2
HAVING COUNT(DISTINCT deliverySlaDays) > 1;

-- NRD-HOME has 2 and 3 in services.csv, MIN() grabs 2 for now
WITH svc_sla AS (
  SELECT
    carrierCode,
    serviceCode,
    MIN(deliverySlaDays) AS sla_days
  FROM read_csv('./master_data/services.csv', header=true)
  GROUP BY 1, 2
),
-- First and latest scan timestamps per parcel.
parcel_scans AS (
  SELECT
    parcelId,
    MIN(eventTime) FILTER (WHERE status = 'PICKED_UP') AS picked_up_at,
    MIN(eventTime) FILTER (WHERE status = 'DELIVERED') AS delivered_at,
  FROM read_json_auto('./scan_events.jsonl')
  GROUP BY 1
)
-- Bucket shipments by pickup, delivery, and whether they passed SLA by Nov 16.
SELECT
  s.carrierCode,
  s.serviceCode,
  svc_sla.sla_days,
  CASE
    WHEN parcel_scans.picked_up_at IS NULL THEN 'no_mapped_pickup'
    WHEN parcel_scans.delivered_at IS NOT NULL THEN 'delivered'
    WHEN DATE_DIFF('day', parcel_scans.picked_up_at, TIMESTAMPTZ '2026-11-16 00:00:00Z') > svc_sla.sla_days THEN 'overdue_or_missing'
    ELSE 'in_transit_or_within_sla'
  END AS lifecycle_bucket,
  COUNT(*) AS parcel_count
FROM read_csv('./shipments.csv', header=true) s
LEFT JOIN svc_sla
  ON s.carrierCode = svc_sla.carrierCode
 AND s.serviceCode = svc_sla.serviceCode
LEFT JOIN parcel_scans
  ON s.parcelId = parcel_scans.parcelId
GROUP BY 1, 2, 3, 4
ORDER BY 1, 2, 4;

-- NRD-HOME has 2 and 3 in services.csv, MIN() grabs 2 for now
WITH svc_sla AS (
  SELECT
    carrierCode,
    serviceCode,
    MIN(deliverySlaDays) AS sla_days
  FROM read_csv('./master_data/services.csv', header=true)
  GROUP BY 1, 2
),
parcel_scans AS (
  SELECT
    parcelId,
    MIN(eventTime) FILTER (WHERE status = 'PICKED_UP') AS picked_up_at,
    MIN(eventTime) FILTER (WHERE status = 'DELIVERED') AS delivered_at
  FROM read_json_auto('./scan_events.jsonl')
  GROUP BY 1
)
SELECT
  DATE_TRUNC('day', s.bookedAt)::DATE AS booked_day,
  s.carrierCode,
  CASE
    WHEN parcel_scans.picked_up_at IS NULL THEN 'no_mapped_pickup'
    WHEN parcel_scans.delivered_at IS NOT NULL THEN 'delivered'
    WHEN DATE_DIFF('day', parcel_scans.picked_up_at, TIMESTAMPTZ '2026-11-16 00:00:00Z') > svc_sla.sla_days THEN 'overdue_or_missing'
    ELSE 'in_transit_or_within_sla'
  END AS lifecycle_bucket,
  COUNT(*) AS parcels
FROM read_csv('./shipments.csv', header=true) s
LEFT JOIN svc_sla
  ON s.carrierCode = svc_sla.carrierCode
 AND s.serviceCode = svc_sla.serviceCode
LEFT JOIN parcel_scans
  ON s.parcelId = parcel_scans.parcelId
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;

-- clock diff in min + count of rows where receivedAt < eventTime
SELECT
  carrierCode,
  source,
  COUNT(*) AS events,
  ROUND(MEDIAN(DATE_DIFF('second', eventTime, receivedAt)) / 60.0, 2) AS median_lag_min,
  ROUND(QUANTILE_CONT(DATE_DIFF('second', eventTime, receivedAt), 0.95) / 60.0, 2) AS p95_lag_min,
  COUNT(*) FILTER (WHERE receivedAt < eventTime) AS inverted_rows
FROM read_json_auto('./scan_events.jsonl')
GROUP BY 1, 2
ORDER BY 1, 2;