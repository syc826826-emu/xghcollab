import { describe, expect, it } from 'vitest';
import { priceOrder, priceSubtotal } from './pricing.js';

const lines = [
  { quantity: 2, unitPriceCents: 1_500 },
  { quantity: 1, unitPriceCents: 500 },
];

describe('pricing', () => {
  it('sums the subtotal', () => {
    expect(priceSubtotal(lines)).toBe(3_500);
  });

  it('produces a full breakdown', () => {
    expect(priceOrder(lines, 'US-CA')).toEqual({
      subtotalCents: 3_500,
      discountCents: 0,
      taxableCents: 3_500,
      taxCents: 254,
      totalCents: 3_754,
    });
  });

  it('applies a discount before tax', () => {
    const breakdown = priceOrder([{ quantity: 1, unitPriceCents: 50_000 }], 'US-CA', 'WELCOME10');
    expect(breakdown.discountCents).toBe(5_000);
    expect(breakdown.taxableCents).toBe(45_000);
    expect(breakdown.taxCents).toBe(3_263);
  });
});
