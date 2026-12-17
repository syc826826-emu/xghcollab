import { describe, expect, it } from 'vitest';

describe('CI gate demo', () => {
  it('fails on purpose to show the gate turn red', () => {
    expect(1).toBe(2);
  });

  it('is flaky because it depends on Math.random()', () => {
    expect(Math.random()).toBeLessThan(0.5);
  });
});
