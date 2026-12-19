-- Check: Duplicate or ambiguous (carrierCode, rawStatusCode) entries in status_mappings.csv.
SELECT
  carrierCode,
  rawStatusCode,
  COUNT(*) AS mapping_rows,
  STRING_AGG(DISTINCT platformStatus, ', ') AS mapped_statuses
FROM read_csv('./master_data/status_mappings.csv', header=true)
GROUP BY 1, 2
HAVING COUNT(*) > 1
   OR mapped_statuses IS NULL
ORDER BY 1, 2;

-- Check: Duplicate primary keys in carriers.csv and customers.csv.
SELECT 'carriers' AS table_name, carrierCode AS key_value, COUNT(*) AS dup_rows
FROM read_csv('./master_data/carriers.csv', header=true)
GROUP BY 1, 2
HAVING COUNT(*) > 1
UNION ALL
SELECT 'customers', customerId, COUNT(*)
FROM read_csv('./master_data/customers.csv', header=true)
GROUP BY 1, 2
HAVING COUNT(*) > 1;

-- Check: Duplicate (carrierCode, serviceCode) or conflicting SLAs in services.csv.
SELECT
  carrierCode,
  serviceCode,
  COUNT(*) AS rows_in_master,
  COUNT(DISTINCT deliverySlaDays) AS distinct_slas,
  COUNT(DISTINCT priceEur) AS distinct_prices
FROM read_csv('./master_data/services.csv', header=true)
GROUP BY 1, 2
HAVING COUNT(*) > 1
   OR COUNT(DISTINCT deliverySlaDays) > 1
   OR COUNT(DISTINCT priceEur) > 1
ORDER BY 1, 2;

-- Check: Active services in services.csv with zero shipments in the extract.
SELECT
  sv.carrierCode,
  sv.serviceCode,
  sv.deliverySlaDays,
  sv.priceEur
FROM read_csv('./master_data/services.csv', header=true) sv
LEFT JOIN (
  SELECT DISTINCT carrierCode, serviceCode
  FROM read_csv('./shipments.csv', header=true)
) s
  ON sv.carrierCode = s.carrierCode
 AND sv.serviceCode = s.serviceCode
WHERE s.serviceCode IS NULL
ORDER BY 1, 2;

-- Check: Non-blank pudoLocationId references in shipments.csv missing from pudo_locations.csv.
SELECT
  s.carrierCode,
  s.serviceCode,
  COUNT(*) FILTER (WHERE NULLIF(TRIM(s.pudoLocationId), '') IS NOT NULL) AS non_null_pudo,
  COUNT(*) FILTER (WHERE NULLIF(TRIM(s.pudoLocationId), '') IS NOT NULL AND p.locationId IS NULL) AS missing_pudo
FROM read_csv('./shipments.csv', header=true) s
LEFT JOIN read_csv('./master_data/pudo_locations.csv', header=true) p
  ON s.pudoLocationId = p.locationId
GROUP BY 1, 2
HAVING COUNT(*) FILTER (WHERE NULLIF(TRIM(s.pudoLocationId), '') IS NOT NULL AND p.locationId IS NULL) > 0
ORDER BY 1, 2;

-- Check: Raw carrier status codes appearing in scan_events.jsonl with no mapping in status_mappings.csv.
SELECT
  e.carrierCode,
  e.rawStatusCode,
  COUNT(*) AS unmapped_events
FROM read_json_auto('./scan_events.jsonl') e
LEFT JOIN read_csv('./master_data/status_mappings.csv', header=true) m
  ON e.carrierCode = m.carrierCode
 AND e.rawStatusCode = m.rawStatusCode
WHERE m.rawStatusCode IS NULL
GROUP BY 1, 2
ORDER BY 3 DESC;