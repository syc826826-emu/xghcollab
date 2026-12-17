import { describe, expect, it } from 'vitest';

describe('CI gate', () => {
  it('passes deterministically', () => {
    // The flaky demo was: expect(Math.random()).toBeLessThan(0.5).
    // It now asserts a fixed value, so the result does not depend on chance.
    const values = [3, 1, 2].sort((a, b) => a - b);
    expect(values).toEqual([1, 2, 3]);
  });
});
