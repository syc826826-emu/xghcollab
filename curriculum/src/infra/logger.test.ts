import { describe, expect, it } from 'vitest';
import { createLogger } from './logger.js';

describe('createLogger', () => {
  it('suppresses messages below the minimum level', () => {
    const lines: string[] = [];
    const log = createLogger('warn', (l) => lines.push(l));
    log.debug('d');
    log.info('i');
    log.warn('w');
    log.error('e');
    expect(lines).toEqual(['[WARN] w', '[ERROR] e']);
  });

  it('defaults to info', () => {
    const lines: string[] = [];
    createLogger(undefined, (l) => lines.push(l)).info('hello');
    expect(lines).toEqual(['[INFO] hello']);
  });
});
