# ADR 0001 — Export status transport

- **Status:** Accepted
- **Date:** 2026-12-17
- **Lab:** Lab 02

## Context

Customers export their order history as CSV. Large exports take long enough
that the export screen needs a way to report progress. The team discussed two
options in the RFC discussion _Polling vs SSE for export status?_: the client
polls a status endpoint on an interval, or the server pushes progress events
over Server-Sent Events (SSE).

The service has no HTTP server yet, and the deployment target sits behind a
proxy with a short idle timeout. There is no existing push infrastructure, and
the export screen is a simple page already built around request/response calls.

## Decision

We will expose an export-status endpoint that the client polls at a fixed
interval until the export finishes. SSE is not adopted now.

## Consequences

- The client stays simple: no long-lived connection, no reconnection logic and
  no proxy idle-timeout tuning. It works with the existing request/response
  stack.
- Status is eventually consistent: the screen can lag by up to one polling
  interval, and every poll costs a request.
- The polling interval becomes shared policy between the web client and the
  API; it is documented alongside the status endpoint.
- If progress latency becomes a real problem, SSE can be added later without
  breaking the polling endpoint.

## Alternatives considered

- **Server-Sent Events (SSE).** Lower latency and one connection per export,
  but it needs a long-lived HTTP connection the current proxy may time out,
  plus reconnection and event-replay logic the client does not have. Deferred
  until the transport and the proxy allow it.
- **WebSockets.** Bidirectional and heavier than one-way progress needs;
  rejected for the same reasons as SSE, with more infrastructure.
- **No status endpoint (synchronous export).** Simplest, but long exports block
  the request — and the spinner bug in the support queue shows what that feels
  like.

<!-- produced-by: Lab 02 — triage-and-discuss -->
