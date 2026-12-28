SELECT (*) FROM read_csv_auto('./master_data/status_mappings.csv') WHERE carrierCode = 'SWP';

SELECT carrierCode,serviceCode,rawStatusCode,status FROM read_csv_auto('./scan_events.csv') WHERE carrierCode = 'SWP';
