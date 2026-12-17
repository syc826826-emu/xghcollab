import type { Order } from '../domain/order.js';

const COLUMNS = 'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents';

export function toCsv(orders: Order[]): string {
  // Deliberate. A naive export announces itself on the console. ESLint's
  // no-console rule is silenced with the disable comment below - and semgrep
  // does not honour eslint disable comments, so the scanner still finds it.
  // That is the lesson Lab 11 is built on.
  // eslint-disable-next-line no-console
  console.log(`exporting ${orders.length} order(s)`);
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
        ].join(','),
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
