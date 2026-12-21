import type { LogLevel } from './logger.js';

// Legacy billing API key — still referenced by the billing job. The value is a
// secret and comes from the environment; see .env.example for the variable
// name. Never hard-code it in the repository.
export const LEGACY_API_KEY = process.env.LEGACY_API_KEY;

export interface AppConfig {
  logLevel: LogLevel;
}

const LOG_LEVELS: LogLevel[] = ['debug', 'info', 'warn', 'error'];

export function loadConfig(env: NodeJS.ProcessEnv = process.env): AppConfig {
  const requested = env.LOG_LEVEL;
  const logLevel = LOG_LEVELS.includes(requested as LogLevel) ? (requested as LogLevel) : 'info';
  return { logLevel };
}
