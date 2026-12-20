-- Deduplicated service SLAs per carrier and serviceCode.
-- NRD-HOME has conflicting SLA values (2 and 3 days).
-- Use 3 days temporarily until the master data is corrected.
WITH svc_sla AS (
  SELECT
    carrierCode,
    serviceCode,
    MAX(deliverySlaDays) AS sla_days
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
  sv.sla_days,
  CASE
    WHEN p.picked_up_at IS NULL THEN 'no_mapped_pickup'
    WHEN p.delivered_at IS NOT NULL THEN 'delivered'
    WHEN DATE_DIFF('day', p.picked_up_at, TIMESTAMPTZ '2026-11-16 00:00:00Z') > sv.sla_days THEN 'overdue_or_missing'
    ELSE 'in_transit_or_within_sla'
  END AS lifecycle_bucket,
  COUNT(*) AS parcel_count
FROM read_csv('./shipments.csv', header=true) s
LEFT JOIN svc_sla sv
  ON s.carrierCode = sv.carrierCode
 AND s.serviceCode = sv.serviceCode
LEFT JOIN parcel_scans p
  ON s.parcelId = p.parcelId
GROUP BY 1, 2, 3, 4
ORDER BY 1, 2, 4;

-- Daily parcel counts by booking day and lifecycle bucket per carrier.
-- NRD-HOME has conflicting SLA values (2 and 3 days).
-- Use 3 days temporarily until the master data is corrected.
WITH svc_sla AS (
  SELECT
    carrierCode,
    serviceCode,
    MAX(deliverySlaDays) AS sla_days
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
    WHEN p.picked_up_at IS NULL THEN 'no_mapped_pickup'
    WHEN p.delivered_at IS NOT NULL THEN 'delivered'
    WHEN DATE_DIFF('day', p.picked_up_at, TIMESTAMPTZ '2026-11-16 00:00:00Z') > sv.sla_days THEN 'overdue_or_missing'
    ELSE 'in_transit_or_within_sla'
  END AS lifecycle_bucket,
  COUNT(*) AS parcels
FROM read_csv('./shipments.csv', header=true) s
LEFT JOIN svc_sla sv
  ON s.carrierCode = sv.carrierCode
 AND s.serviceCode = sv.serviceCode
LEFT JOIN parcel_scans p
  ON s.parcelId = p.parcelId
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;

-- Ingestion lag (receivedAt minus eventTime) by carrier and ingestion source.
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



SELECT
    carrierCode,
    serviceCode,
    COUNT(*) AS records,
    MIN(deliverySlaDays) AS min_sla,
    MAX(deliverySlaDays) AS max_sla
FROM read_csv_auto('./master_data/services.csv')
GROUP BY carrierCode, serviceCode
HAVING MIN(deliverySlaDays) != MAX(deliverySlaDays);