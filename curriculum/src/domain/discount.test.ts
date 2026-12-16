import { describe, expect, it } from 'vitest';
import { discountCents } from './discount.js';

describe('discount', () => {
  it('returns zero when no code is supplied', () => {
    expect(discountCents(100_000)).toBe(0);
  });

  it('rejects an unknown code', () => {
    expect(() => discountCents(100_000, 'NOPE')).toThrow('unknown discount code: NOPE');
  });

  it('ignores a code whose minimum subtotal is not met', () => {
    expect(discountCents(100, 'WELCOME10')).toBe(0);
  });

  it('applies the percentage once the minimum is met', () => {
    expect(discountCents(50_000, 'WELCOME10')).toBe(5_000);
    expect(discountCents(200_000, 'BULK15')).toBe(30_000);
  });
});
