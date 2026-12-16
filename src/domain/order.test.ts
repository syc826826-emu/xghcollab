import { describe, expect, it } from 'vitest';
import { createOrder } from './order.js';

describe('createOrder', () => {
  const line = { sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 };

  it('builds an order with an ISO timestamp', () => {
    const order = createOrder('o-1', 'c-1', 'US-CA', [line], new Date('2026-01-02T03:04:05Z'));
    expect(order.id).toBe('o-1');
    expect(order.placedAt).toBe('2026-01-02T03:04:05.000Z');
    expect(order.lines).toHaveLength(1);
  });

  it('rejects an order with no lines', () => {
    expect(() => createOrder('o-1', 'c-1', 'US-CA', [])).toThrow('at least one line');
  });

  it('rejects a non-positive quantity', () => {
    expect(() => createOrder('o-1', 'c-1', 'US-CA', [{ ...line, quantity: 0 }])).toThrow(
      'invalid quantity for SKU-1',
    );
  });

  it('rejects a negative unit price', () => {
    expect(() => createOrder('o-1', 'c-1', 'US-CA', [{ ...line, unitPriceCents: -1 }])).toThrow(
      'invalid unit price for SKU-1',
    );
  });
});
