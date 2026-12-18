import { describe, expect, it } from 'vitest';
import { taxCents, taxRateBps } from './tax.js';

describe('tax', () => {
  it('exposes the rate in basis points', () => {
    expect(taxRateBps('US-CA')).toBe(725);
    expect(taxRateBps('GB')).toBe(2000);
  });

  it('accepts region codes in any case', () => {
    expect(taxRateBps('us-ca')).toBe(725);
    expect(taxCents(10_000, 'gb')).toBe(2_000);
  });

  it('rejects an unknown region', () => {
    expect(() => taxRateBps('MARS')).toThrow('unknown region: MARS');
  });

  it('computes tax in cents, rounded to the nearest cent', () => {
    expect(taxCents(10_000, 'US-CA')).toBe(725);
    expect(taxCents(999, 'US-CA')).toBe(72);
  });

  it('rounds half a cent up rather than down', () => {
    expect(taxCents(1_000, 'US-CA')).toBe(73);
  });
});
