-- 1. Count records in the main files.
SELECT 'shipments' AS file, COUNT(*) AS total FROM read_csv_auto('./shipments.csv')
UNION ALL
SELECT 'scan_events', COUNT(*) FROM read_json_auto('./scan_events.jsonl')
UNION ALL
SELECT 'app_logs', COUNT(*) FROM read_csv_auto('./app_logs.csv');

-- 2. Check duplicate shipment and scan IDs.
SELECT
    COUNT(*) AS total_shipments,
    COUNT(DISTINCT parcelId) AS unique_parcels,
    COUNT(DISTINCT trackingNumber) AS unique_tracking
FROM read_csv_auto('./shipments.csv');

SELECT
    COUNT(*) AS total_scans,
    COUNT(DISTINCT _id) AS unique_scan_ids
FROM read_json_auto('./scan_events.jsonl');

-- 3. Check missing important shipment information.
SELECT
    COUNT(*) FILTER (WHERE parcelId IS NULL) AS missing_parcel_id,
    COUNT(*) FILTER (WHERE trackingNumber IS NULL) AS missing_tracking,
    COUNT(*) FILTER (WHERE customerId IS NULL) AS missing_customer
FROM read_csv_auto('./shipments.csv');

-- 4. Find carrier statuses that have no platform mapping.
SELECT
    carrierCode,
    rawStatusCode,
    COUNT(*) AS affected_rows
FROM read_json_auto('./scan_events.jsonl')
WHERE rawStatusCode IS NOT NULL
  AND (status IS NULL OR TRIM(status) = '')
GROUP BY carrierCode, rawStatusCode
ORDER BY affected_rows DESC;

-- 5. Check shipment references to missing PUDO locations.
SELECT serviceCode,
COUNT(*) AS missing_pudo_refs
FROM read_csv_auto('./shipments.csv') s
LEFT JOIN read_csv_auto('./master_data/pudo_locations.csv') p
    ON s.pudoLocationId = p.locationId
WHERE s.pudoLocationId IS NOT NULL
  AND TRIM(s.pudoLocationId) != ''
  AND p.locationId IS NULL
  GROUP BY serviceCode;

-- 6. Check unusual event timestamps.
SELECT
    carrierCode,
    COUNT (*) AS total_scanned_events,
    COUNT(*) FILTER (
        WHERE receivedAt < eventTime
    ) AS received_before_event,
    COUNT(*) FILTER (
        WHERE eventTime < TIMESTAMPTZ '2026-11-02 00:00:00Z'
           OR eventTime >= TIMESTAMPTZ '2026-11-16 00:00:00Z'
    ) AS outside_period,
    COUNT(*) FILTER (
        WHERE CAST(eventTime AS VARCHAR) LIKE '1970-01-01%'
    ) AS epoch_dates
FROM read_json_auto('./scan_events.jsonl')
GROUP BY carrierCode
ORDER BY carrierCode;
