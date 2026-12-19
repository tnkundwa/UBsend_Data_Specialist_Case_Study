Unmapped SWP PU2 scans (377 events — High): Blocks PICKED_UP mapping and can stop invoicing.
Timestamp inversions on CBX (1,807 rows — High): receivedAt < eventTime breaks lag/SLA math; needs timezone/clock verification.
Repeated webhook scans (163 logical groups, 0 exact row clones — Medium): Can double-count metrics; confirm invoicing is idempotent on first PICKED_UP.
Master-data / FK & lifecycle gaps (9 missing PUDO refs on CBX, 3 lifecycle inversions, duplicate NRD-HOME SLA — Low–Medium): Breaks joins or makes SLA lookups ambiguous.
Out-of-window & epoch timestamps (19 eventTime, 1 receivedAt, 9 1970-01-01 rows — Low–Medium): Minor extract leak / parser issue; verify UTC handling.