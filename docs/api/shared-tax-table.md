# Shared tax table (`@syc826826-emu/shared-tax-table`)

The reference for the shared tax-rate package extracted from `orders-api` and
published to GitHub Packages so every application in the organization uses one
table instead of copying it.

## Search before we built

Before creating anything, the organization was searched:

```bash
gh search code "taxRateBps" --owner syc826826-emu
gh search code "taxCents" --owner syc826826-emu
gh search repos "tax" --owner syc826826-emu
gh search repos "platform" --owner syc826826-emu
gh api "orgs/syc826826-emu/repos?per_page=100" --jq '.[].full_name'
```

What we found:

- `gh search code` returned no matches for `taxRateBps` or `taxCents` on this
  run (the code-search index was empty for the organization); `gh search repos
"tax"` also returned none.
- `gh search repos "platform"` found `syc826826-emu/platform-api`, and the
  repos API listed every repository in the organization: `xghcollab`
  (`orders-api`), `platform-api`, `web-app` (and `shared-lib`).
- Direct inspection of the repositories showed the tax table already exists in
  `syc826826-emu/xghcollab`, `src/domain/tax.ts` (`TAX_RATES_BPS`,
  `taxRateBps`, `taxCents`). It did not exist in `platform-api` yet, and
  duplicating it into `web-app` is forbidden — so the logic was contributed
  upward to `platform-api` as a shared package.

In a real enterprise this org-wide visibility is what **Internal Repositories**
(org-wide read access) provides.

## The package

| Field       | Value                                                      |
| ----------- | ---------------------------------------------------------- |
| Name        | `@syc826826-emu/shared-tax-table`                          |
| Version     | `0.1.0`                                                    |
| Registry    | `https://npm.pkg.github.com`                               |
| Source repo | `syc826826-emu/platform-api` (branch `main`, PR #2)        |
| Consumer    | `syc826826-emu/web-app` (`src/checkout.js`)                |
| Issues      | `syc826826-emu/platform-api#1` ↔ `syc826826-emu/web-app#1` |

### API

- `TAX_RATES_BPS` — frozen table in basis points: `US-CA` 725, `US-NY` 400,
  `US-TX` 625, `GB` 2000, `DE` 1900.
- `taxRateBps(region)` — rate for a region code in basis points; region codes
  are matched case-insensitively (`us-ca` → 725); unknown regions throw
  `unknown region: <region>`.
- `taxCents(subtotalCents, region)` — tax in minor units (cents), rounded half
  up (`taxCents(1_000, 'US-CA')` → 73).

The package ships ESM (`index.js`) and TypeScript declarations
(`index.d.ts`), and its own tests (`node --test`).

### Installing it in a consumer

A consumer authenticates to GitHub Packages with a token that has
`read:packages`, for example via `.npmrc`:

```ini
@syc826826-emu:registry=https://npm.pkg.github.com
//npm.pkg.github.com/:_authToken=${NODE_AUTH_TOKEN}
```

```bash
NODE_AUTH_TOKEN=<token with read:packages> npm install @syc826826-emu/shared-tax-table@^0.1.0
```

```js
import { taxCents } from '@syc826826-emu/shared-tax-table';

export function checkoutTotalCents(subtotalCents, region) {
  return subtotalCents + taxCents(subtotalCents, region);
}
```

`web-app` proves the consumer side: `npm install` installs the package from
GitHub Packages, `npm test` passes and imports `taxCents` from the package
(`src/checkout.test.js`), and a wrong range (`^9.9.9`) makes `npm install` fail
with `ETARGET` — the build fails if the dependency is wrong.

### Publishing a new version

From a checkout of `platform-api` with the package files (`package.json`,
`index.js`, `index.d.ts`, `README.md`, `.npmrc`):

```bash
NODE_AUTH_TOKEN=<token with write:packages> npm publish
```

`publishConfig.registry` in `package.json` points at
`https://npm.pkg.github.com`. The token needs `write:packages` and
`read:packages`; refresh the CLI scopes with
`gh auth refresh -h github.com -s write:packages,read:packages`.

## How the cross-repository contribution was made

1. **Propose first (InnerSource courtesy).** An issue was opened in the source
   repository, `syc826826-emu/platform-api#1`, linked to the consumer issue
   `syc826826-emu/web-app#1`, before any code was written.
2. **Shared package in `platform-api`.** Branch `feat/42-shared-tax-table`
   added the module, tests and publish config; PR
   `syc826826-emu/platform-api#2` merged it to `main` and `0.1.0` was published
   to GitHub Packages.
3. **Cross-repository pull request.** `syc826826-emu/web-app#2` is the
   cross-repository PR: base `web-app` `main`, head repository
   `syc826826-emu/shared-lib`, branch `feat/42-shared-tax-table`, carrying the
   shared module files. It was approved by `Merlin-Song` (a `team-core`
   member). Note: GitHub only creates cross-repository pull requests inside one
   fork network — two unrelated repositories in the same organization returned
   HTTP 500 from the API with `head_repo` and a GraphQL error with
   `headRepositoryId`. `shared-lib` was therefore recreated as a fork of
   `web-app` (the old empty repository was renamed to `shared-lib-original`)
   and used as the head repository. `team-core` is not a collaborator on
   `web-app`, so the review could not be requested from the team; it was
   requested from the `team-core` member directly.
4. **Consumer dependency.** `syc826826-emu/web-app#3` added `package.json`
   depending on `@syc826826-emu/shared-tax-table` `^0.1.0`, the `.npmrc`
   registry mapping, `package-lock.json`, `src/checkout.js` and its test, and
   merged to `web-app` `main`.

## Proposing changes back upstream

Do not fork a private copy of the table into the consumer. Instead:

1. Open an issue in `syc826826-emu/platform-api` describing the change and link
   the consumer issue that needs it (propose, then contribute).
2. Create a branch in `platform-api`, change the module and its tests, and open
   a pull request there; bump the version using semver (`0.1.x` fixes, `0.2.0`
   additions, `1.0.0` breaking).
3. Publish the new version to GitHub Packages after the PR merges.
4. Open a pull request in the consumer that updates the dependency range and
   any call sites.
5. For changes that must land across repositories together, use a
   cross-repository pull request from a branch in the same fork network.

## Reflection: what breaks if the repositories are in different organizations?

- **Cross-repository pull requests** need both repositories in the same fork
  network; moving a repository to another organization breaks the inner-source
  PR path.
- **Team-based `CODEOWNERS`** (`@org/team`) only resolves inside the owning
  organization, so ownership rules stop applying.
- **Org-level rulesets / the `apply-rulesets.sh` stand-in**, **organization
  Projects aggregation**, **organization Discussions** and the **shared
  GitHub Packages scope** all assume one organization boundary.
- **Org-wide search and Internal Repositories** stop covering the moved code.

That is why enterprises keep related repositories inside one organization.

<!-- produced-by: Lab 10 — innersource-reuse -->
