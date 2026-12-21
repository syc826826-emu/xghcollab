import { describe, expect, it } from 'vitest';
import { exportOrderCsv, toCsv } from './exportReport.js';
import type { Order } from '../domain/order.js';

const order = (customerId: string): Order => ({
  id: 'o-1',
  customerId,
  region: 'US-CA',
  placedAt: '2026-01-02T03:04:05.000Z',
  lines: [{ sku: 'SKU-1', quantity: 2, unitPriceCents: 1_500 }],
});

const placed = (id: string, placedAt: string): Order => ({
  ...order('c-1'),
  id,
  placedAt,
});

describe('toCsv', () => {
  it('emits a header and one row per order line', () => {
    const csv = toCsv([order('c-1')]);
    expect(csv.split('\n')).toHaveLength(2);
    expect(csv.split('\n')[0]).toBe(
      'order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents',
    );
    expect(csv).toContain('o-1,c-1,US-CA');
  });

  it('emits an empty report for no orders', () => {
    expect(toCsv([])).toBe('order_id,customer_id,region,placed_at,sku,quantity,unit_price_cents');
  });
});

describe('exportOrderCsv', () => {
  const orders = [
    placed('o-1', '2026-01-01T00:00:00.000Z'),
    placed('o-2', '2026-01-15T00:00:00.000Z'),
    placed('o-3', '2026-02-01T00:00:00.000Z'),
  ];

  it('exports every order when no filter is given', () => {
    const csv = exportOrderCsv(orders);
    expect(csv.split('\n')).toHaveLength(4);
    expect(csv).toContain('o-1,c-1,US-CA');
    expect(csv).toContain('o-2,c-1,US-CA');
    expect(csv).toContain('o-3,c-1,US-CA');
  });

  it('filters orders by placedFrom', () => {
    const csv = exportOrderCsv(orders, { placedFrom: '2026-01-15T00:00:00.000Z' });
    expect(csv).not.toContain('o-1,');
    expect(csv).toContain('o-2,c-1,US-CA');
    expect(csv).toContain('o-3,c-1,US-CA');
  });

  it('filters orders by placedTo', () => {
    const csv = exportOrderCsv(orders, { placedTo: '2026-01-15T00:00:00.000Z' });
    expect(csv).toContain('o-1,c-1,US-CA');
    expect(csv).toContain('o-2,c-1,US-CA');
    expect(csv).not.toContain('o-3,');
  });

  it('filters orders by a placedFrom/placedTo range', () => {
    const csv = exportOrderCsv(orders, {
      placedFrom: '2026-01-10T00:00:00.000Z',
      placedTo: '2026-01-31T00:00:00.000Z',
    });
    expect(csv.split('\n')).toHaveLength(2);
    expect(csv).toContain('o-2,c-1,US-CA');
    expect(csv).not.toContain('o-1,');
    expect(csv).not.toContain('o-3,');
  });

  it('emits the same header and row shape as toCsv', () => {
    const csv = exportOrderCsv([order('c-1')]);
    expect(csv).toBe(toCsv([order('c-1')]));
    for (const row of csv.split('\n')) {
      expect(row.split(',')).toHaveLength(7);
    }
  });
});

describe('CSV injection protection', () => {
  it('neutralises a formula in customer_id', () => {
    const csv = exportOrderCsv([order("=cmd|'/c calc'!A1")]);
    expect(csv).toContain("o-1,'=cmd|'/c calc'!A1,US-CA");
  });

  it('quotes a customer_id that contains a comma', () => {
    const csv = exportOrderCsv([order('Acme, Inc.')]);
    expect(csv).toContain('o-1,"Acme, Inc.",US-CA');
  });

  it('quotes a customer_id that contains double quotes', () => {
    const csv = exportOrderCsv([order('Acme "Quoted", Inc.')]);
    expect(csv).toContain('o-1,"Acme ""Quoted"", Inc.",US-CA');
  });

  it('quotes a customer_id that contains a newline', () => {
    const csv = exportOrderCsv([order('Acme\nLtd')]);
    expect(csv).toContain('o-1,"Acme\nLtd",US-CA');
  });

  it('neutralises then quotes a formula that also contains a comma', () => {
    const csv = exportOrderCsv([order('=HYPERLINK("http://example.test","click")')]);
    expect(csv).toContain('o-1,"\'=HYPERLINK(""http://example.test"",""click"")",US-CA');
  });

  it('neutralises every risky leading character', () => {
    for (const prefix of ['+', '-', '@']) {
      const csv = exportOrderCsv([order(`${prefix}1+1`)]);
      expect(csv).toContain(`o-1,'${prefix}1+1,US-CA`);
    }
  });
});
