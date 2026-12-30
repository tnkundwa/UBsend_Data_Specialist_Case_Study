-- Check: Weekly SwiftPost bookings vs mapped PICKED_UP scans and total EUR value.
SELECT
  DATE_TRUNC('week', s.bookedAt)::DATE AS booked_week,
  COUNT(*) AS booked_parcels,
  COUNT(*) FILTER (WHERE p.parcelId IS NOT NULL) AS parcels_with_pickup_status,
  ROUND(SUM(s.priceEur), 2) AS total_price_eur,
  ROUND(COALESCE(SUM(s.priceEur) FILTER (WHERE p.parcelId IS NOT NULL), 0), 2) AS picked_up_price_eur
FROM read_csv('./shipments.csv', header=true) s
LEFT JOIN (
  SELECT DISTINCT parcelId
  FROM read_json_auto('./scan_events.jsonl')
  WHERE status = 'PICKED_UP'
) p
  ON s.parcelId = p.parcelId
WHERE s.carrierCode = 'SWP'
GROUP BY 1
ORDER BY 1;

-- How many SWP parcels without PICKED_UP actually have an unmapped PU2 event, and their total EUR value.
WITH swp_no_pickup AS (
  SELECT DISTINCT s.parcelId, s.priceEur
  FROM read_csv('./shipments.csv', header=true) s
  LEFT JOIN read_json_auto('./scan_events.jsonl') e
    ON e.parcelId = s.parcelId
   AND e.status = 'PICKED_UP'
  WHERE s.carrierCode = 'SWP'
    AND e.parcelId IS NULL
),
pu2_parcels AS (
  SELECT DISTINCT e.parcelId
  FROM read_json_auto('./scan_events.jsonl') e
  WHERE e.rawStatusCode = 'PU2'
    AND e.parcelId IS NOT NULL
)
SELECT
  COUNT(*) AS swp_no_pickup_parcels,
  COUNT(pu2_parcels.parcelId) AS parcels_with_pu2_event,
  ROUND(SUM(swp_no_pickup.priceEur), 2) AS unpicked_booking_eur
FROM swp_no_pickup
LEFT JOIN pu2_parcels
  ON pu2_parcels.parcelId = swp_no_pickup.parcelId;

-- Daily SWP event breakdown (mapped PICKED_UP vs unmapped events).
SELECT
  DATE_TRUNC('day', eventTime)::DATE AS event_day,
  COUNT(*) AS total_events,
  COUNT(*) FILTER (WHERE status = 'PICKED_UP') AS picked_up_events,
  COUNT(*) FILTER (WHERE status IS NULL) AS unmapped_events
FROM read_json_auto('./scan_events.jsonl')
WHERE carrierCode = 'SWP'
GROUP BY 1
ORDER BY 1;

-- Distinct critical/error log messages in app_logs.csv.
SELECT DISTINCT cloud_RoleName, severityLevel, message
FROM read_csv('./app_logs.csv', header=true)
WHERE severityLevel >= 3
ORDER BY 1, 2;

-- Daily eurolink-integration errors (severityLevel >= 3) in app_logs.csv.
SELECT
  DATE_TRUNC('day', "timestamp")::DATE AS log_day,
  cloud_RoleName,
  severityLevel,
  COUNT(*) AS error_lines
FROM read_csv('./app_logs.csv', header=true)
WHERE cloud_RoleName = 'eurolink-integration'
  AND severityLevel >= 3
GROUP BY 1, 2, 3
ORDER BY 1;

-- Nordic Home Store (C-1003) daily EuroLink (ELX) bookings and scan coverage.
SELECT
  DATE_TRUNC('day', s.bookedAt)::DATE AS booked_day,
  COUNT(*) AS booked_parcels,
  COUNT(*) FILTER (WHERE e.parcelId IS NOT NULL) AS parcels_with_any_scan,
  MAX(e.last_event_at) AS latest_scan_time
FROM read_csv('./shipments.csv', header=true) s
LEFT JOIN (
  SELECT parcelId, MAX(eventTime) AS last_event_at
  FROM read_json_auto('./scan_events.jsonl')
  WHERE carrierCode = 'ELX'
  GROUP BY 1
) e
  ON s.parcelId = e.parcelId
WHERE s.customerId = 'C-1003'
  AND s.carrierCode = 'ELX'
GROUP BY 1
ORDER BY 1;
