export type LogLevel = 'debug' | 'info' | 'warn' | 'error';

const SEVERITY: Record<LogLevel, number> = { debug: 10, info: 20, warn: 30, error: 40 };

export interface Logger {
  debug(message: string): void;
  info(message: string): void;
  warn(message: string): void;
  error(message: string): void;
}

export function createLogger(
  min: LogLevel = 'info',
  // eslint-disable-next-line no-console
  sink: (line: string) => void = console.log,
): Logger {
  const emit =
    (level: LogLevel) =>
    (message: string): void => {
      if (SEVERITY[level] >= SEVERITY[min]) {
        sink(`[${level.toUpperCase()}] ${message}`);
      }
    };
  return {
    debug: emit('debug'),
    info: emit('info'),
    warn: emit('warn'),
    error: emit('error'),
  };
}
