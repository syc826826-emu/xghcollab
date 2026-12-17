# Export orders as CSV

`exportOrderCsv` returns a CSV report of orders, optionally filtered by the
order's `placedAt` timestamp.

## Signature

```ts
exportOrderCsv(
  orders: Order[],
  filter?: { placedFrom?: string; placedTo?: string },
): string;
```

## Behaviour

- The response is CSV with a header row:
  `order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents`.
- One row per order line, with the same row shape as `toCsv`.
- `placedFrom` and `placedTo` are inclusive bounds on `placedAt` (ISO 8601
  timestamps). Omit a bound to leave that side unbounded.
- When no orders match, only the header row is returned.

## Example

```ts
exportOrderCsv(orders, {
  placedFrom: '2026-01-10T00:00:00.000Z',
  placedTo: '2026-01-31T00:00:00.000Z',
});
```

Returns:

```csv
order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents
o-2,c-1,US-CA,2026-01-15T00:00:00.000Z,SKU-1,2,1500
```

<!-- produced-by: Lab 01 — issue-to-pr -->
