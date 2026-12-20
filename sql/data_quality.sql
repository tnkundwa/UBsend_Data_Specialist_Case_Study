-- Row counts across raw files to confirm export equivalence (JSONL vs CSV).
SELECT 'shipments' AS source_name, COUNT(*) AS row_count FROM read_csv_auto('./shipments.csv')
UNION ALL
SELECT 'scan_events_csv', COUNT(*) FROM read_csv_auto('./scan_events.csv')
UNION ALL
SELECT 'scan_events_jsonl', COUNT(*) FROM read_json_auto('./scan_events.jsonl')
UNION ALL
SELECT 'app_logs', COUNT(*) FROM read_csv_auto('./app_logs.csv');

-- Uniqueness of keys in shipments and scan_events.
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT parcelId) AS distinct_parcels,
  COUNT(DISTINCT trackingNumber) AS distinct_tracking
FROM read_csv('./shipments.csv', header=true);

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT _id) AS distinct_ids
FROM read_json_auto('./scan_events.jsonl');

-- Scans where the carrier sent a code, but our mapping table left status blank.
SELECT
  COUNT(*) AS total_rows,
  COUNT(*) FILTER (WHERE NULLIF(TRIM(rawStatusCode), '') IS NOT NULL AND NULLIF(TRIM(status), '') IS NULL) AS unmapped_rows
FROM read_json_auto('./scan_events.jsonl');

-- Logical duplicate scans (same parcel, code, eventTime, source) and _id spread.
SELECT
  parcelId,
  rawStatusCode,
  status,
  eventTime,
  source,
  COUNT(*) AS rows_in_group,
  COUNT(DISTINCT _id) AS distinct_ids,
  MIN(receivedAt) AS first_received,
  MAX(receivedAt) AS last_received
FROM read_json_auto('./scan_events.jsonl')
GROUP BY 1, 2, 3, 4, 5
HAVING COUNT(*) > 1
ORDER BY rows_in_group DESC;

-- Scans that don't match any shipment, and shipments pointing to a PUDO ID that isn't in master data.
SELECT COUNT(*) AS orphan_events
FROM read_json_auto('./scan_events.jsonl') e
LEFT JOIN read_csv('./shipments.csv', header=true) s
  ON e.parcelId = s.parcelId
WHERE s.parcelId IS NULL;

SELECT
  s.carrierCode,
  s.serviceCode,
  COUNT(*) FILTER (WHERE NULLIF(TRIM(s.pudoLocationId), '') IS NOT NULL AND p.locationId IS NULL) AS missing_pudo_refs
FROM read_csv('./shipments.csv', header=true) s
LEFT JOIN read_csv('./master_data/pudo_locations.csv', header=true) p
  ON s.pudoLocationId = p.locationId
GROUP BY 1, 2
HAVING COUNT(*) FILTER (WHERE NULLIF(TRIM(s.pudoLocationId), '') IS NOT NULL AND p.locationId IS NULL) > 0;

-- Timestamp sanity (receivedAt < eventTime, out-of-window, and epoch defaults).
SELECT
  carrierCode,
  COUNT(*) FILTER (WHERE receivedAt < eventTime) AS inverted_rows,
  COUNT(*) FILTER (WHERE eventTime < TIMESTAMPTZ '2026-11-02 00:00:00Z' OR eventTime >= TIMESTAMPTZ '2026-11-16 00:00:00Z') AS outside_window_event_time,
  COUNT(*) FILTER (WHERE CAST(eventTime AS VARCHAR) LIKE '1970-01-01%') AS epoch_events
FROM read_json_auto('./scan_events.jsonl')
GROUP BY 1
ORDER BY 1;