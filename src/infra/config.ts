import type { LogLevel } from './logger.js';

export interface AppConfig {
  logLevel: LogLevel;
}

const LOG_LEVELS: LogLevel[] = ['debug', 'info', 'warn', 'error'];

export function loadConfig(env: NodeJS.ProcessEnv = process.env): AppConfig {
  const requested = env.LOG_LEVEL;
  const logLevel = LOG_LEVELS.includes(requested as LogLevel) ? (requested as LogLevel) : 'info';
  return { logLevel };
}
