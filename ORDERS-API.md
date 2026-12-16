# orders-api

Order management API for Northwind Trading. Handles order capture, pricing
(subtotal, discount, tax) and CSV report export.

## Getting started

```bash
pnpm install
pnpm verify
```

## Layout

| Path                            | Purpose                                                                       |
| ------------------------------- | ----------------------------------------------------------------------------- |
| `src/domain/`                   | Pure business rules — order shape, tax table, discounts, pricing. No I/O.     |
| `src/application/`              | Use cases. `placeOrder`, `exportReport`.                                      |
| `src/infra/`                    | Adapters — repository interface and in-memory implementation, logger, config. |
| `docs/`                         | Documentation produced by working on this service.                            |
| `setup.md`, `labs/`, `scripts/` | The training overlay. Not part of the product.                                |

## Commands

| Command              | Purpose                                    |
| -------------------- | ------------------------------------------ |
| `pnpm build`         | Compile to `dist/`.                        |
| `pnpm typecheck`     | Type-check without emitting.               |
| `pnpm lint`          | ESLint, type-aware.                        |
| `pnpm format:check`  | Prettier check.                            |
| `pnpm test`          | Vitest.                                    |
| `pnpm test:coverage` | Vitest with coverage thresholds enforced.  |
| `pnpm verify`        | Everything above, in the order CI runs it. |

## Status

Under active development. See `docs/` for the current state of play.
