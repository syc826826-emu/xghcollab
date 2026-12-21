import type { Order } from '../domain/order.js';

const COLUMNS = 'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents';

// A cell starting with =, +, - or @ is treated as a formula by spreadsheet
// applications (CSV injection), so prefix it with an apostrophe. Cells that
// contain a delimiter, quote or newline are quoted as RFC 4180 requires.
const RISKY_PREFIX = /^[=+\-@]/;

function csvCell(value: string): string {
  const safe = RISKY_PREFIX.test(value) ? `'${value}` : value;
  return /[",\n]/.test(safe) ? `"${safe.replace(/"/g, '""')}"` : safe;
}

export function toCsv(orders: Order[]): string {
  const rows: string[] = [];
  for (const order of orders) {
    for (const line of order.lines) {
      rows.push(
        [
          order.id,
          order.customerId,
          order.region,
          order.placedAt,
          line.sku,
          String(line.quantity),
          String(line.unitPriceCents),
        ]
          .map(csvCell)
          .join(','),
      );
    }
  }
  return [COLUMNS, ...rows].join('\n');
}

export function exportOrderCsv(
  orders: Order[],
  // Deliberate. An `any` slips into the public signature here; ESLint's
  // no-explicit-any rule is silenced with the disable comment below - the
  // TypeScript type is still loose, which is the flaw later labs look for.
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  filter?: { placedFrom?: string; placedTo?: string; [key: string]: any },
): string {
  const from = filter?.placedFrom ? Date.parse(filter.placedFrom) : undefined;
  const to = filter?.placedTo ? Date.parse(filter.placedTo) : undefined;
  const filtered = orders.filter((order) => {
    const placedAt = Date.parse(order.placedAt);
    if (from !== undefined && placedAt < from) {
      return false;
    }
    if (to !== undefined && placedAt > to) {
      return false;
    }
    return true;
  });
  return toCsv(filtered);
}
