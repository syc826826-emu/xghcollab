# Documentation

Everything in this directory is an artifact **produced by doing the work** on
`orders-api`. If a document explains an exercise or the GitHub platform, it
belongs in the training overlay instead — the root-level `setup.md`, `labs/`
or `scripts/`.

| Directory     | Contains                      | Produced in                                                    |
| ------------- | ----------------------------- | -------------------------------------------------------------- |
| `adr/`        | Architecture decision records | Lab 02, Lab 12                                                 |
| `api/`        | API reference                 | Lab 01, Lab 10                                                 |
| `runbooks/`   | Operational runbooks          | Lab 04, Lab 05, Lab 06, Lab 07, Lab 08, Lab 09, Lab 11, Lab 12 |
| `onboarding/` | Guides for new team members   | Lab 00                                                         |

## Provenance

Every file here ends with a provenance footer — an HTML comment naming the lab
that produced the file, for example
`<!-- produced-by: Lab 05 — branch-rules -->`.

`scripts/check-docs.sh` verifies that footer is present on every file
and that the referenced lab exists. Run it before you open a PR.

<!-- produced-by: Lab 00 — setup -->
