export interface DiscountRule {
  code: string;
  percentBps: number;
  minSubtotalCents: number;
}

export const DISCOUNTS: DiscountRule[] = [
  { code: 'WELCOME10', percentBps: 1_000, minSubtotalCents: 5_000 },
  { code: 'BULK15', percentBps: 1_500, minSubtotalCents: 100_000 },
];

export function discountCents(subtotalCents: number, code?: string): number {
  if (code === undefined) {
    return 0;
  }
  const rule = DISCOUNTS.find((r) => r.code === code);
  if (rule === undefined) {
    throw new Error(`unknown discount code: ${code}`);
  }
  if (subtotalCents < rule.minSubtotalCents) {
    return 0;
  }
  return Math.round((subtotalCents * rule.percentBps) / 10_000);
}
