import { describe, expect, it } from 'vitest';
import { placeOrder } from './placeOrder.js';
import { InMemoryOrderRepository } from '../infra/inMemoryOrderRepository.js';

describe('placeOrder', () => {
  it('saves the order and returns its pricing', () => {
    const repo = new InMemoryOrderRepository();
    const result = placeOrder(
      {
        id: 'o-1',
        customerId: 'c-1',
        region: 'US-CA',
        lines: [{ sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 }],
      },
      repo,
      new Date('2026-01-02T03:04:05Z'),
    );

    expect(result.pricing.totalCents).toBe(3_218);
    expect(repo.findById('o-1')).toEqual(result.order);
  });

  it('does not persist an order that fails validation', () => {
    const repo = new InMemoryOrderRepository();
    expect(() =>
      placeOrder({ id: 'o-2', customerId: 'c-1', region: 'US-CA', lines: [] }, repo),
    ).toThrow('at least one line');
    expect(repo.all()).toHaveLength(0);
  });
});
