# Part 5: Master Data Review and Validation

## Issues Found

| Issue | Finding | Recommended action |
| --- | --- | --- |
| Conflicting status mapping | CityBox code `RDY` maps to both `READY_AT_PUDO` and `DELIVERED`. | Confirm the correct meaning with CityBox and keep one mapping. |
| Missing status mapping | 377 SwiftPost events use unmapped code `PU2`. | Confirm its meaning with SwiftPost, add the correct mapping and review affected parcels and invoices. |
| Conflicting service SLA | `NRD-HOME` has two SLA values: 2 and 3 days. Both have a price of €7.90. | Confirm the correct SLA and remove the duplicate service record. |
| Missing PUDO references | Nine CityBox shipments reference locations missing from `pudo_locations.csv`. | Obtain the correct location records and validate references when shipments are created. |

**Unused services:** Identify services with no bookings over the previous 14 days and flag them for review. Do not automatically reject or remove them.

No duplicate carrier codes or customer IDs were found.

## Scheduled Validation

I would run these checks daily and whenever master data is changed:

1. **Status mappings:** Flag duplicate carrier/status codes and missing platform statuses.
2. **Carrier and customer records:** Check for duplicate IDs.
3. **Services:** Check for duplicate carrier/service combinations and conflicting SLA or price values.
4. **Unused services:** Warn when active services have no bookings over the previous 14 days.
5. **PUDO locations:** Flag shipment references that do not exist in the PUDO master.
6. **New carrier status codes:** Flag scan events that arrive without a matching status mapping.

Duplicate keys, missing mappings and invalid PUDO references should be treated as errors requiring correction. Unused services should be reviewed rather than automatically rejected.