export interface OrderLine {
  sku: string;
  quantity: number;
  unitPriceCents: number;
}

export interface Order {
  id: string;
  customerId: string;
  region: string;
  lines: OrderLine[];
  placedAt: string;
}

export function createOrder(
  id: string,
  customerId: string,
  region: string,
  lines: OrderLine[],
  now: Date = new Date(),
): Order {
  if (lines.length === 0) {
    throw new Error(`order ${id} must have at least one line`);
  }
  for (const line of lines) {
    if (line.quantity <= 0) {
      throw new Error(`invalid quantity for ${line.sku}`);
    }
    if (line.unitPriceCents < 0) {
      throw new Error(`invalid unit price for ${line.sku}`);
    }
  }
  return { id, customerId, region, lines, placedAt: now.toISOString() };
}
