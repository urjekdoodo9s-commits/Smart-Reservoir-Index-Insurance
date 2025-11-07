# Smart-Reservoir-Index-Insurance

Coverage for irrigation users based on reservoir storage indices.

This Clarinet project contains two independent Clarity smart contracts:

- storage-oracle: Records reservoir storage levels and inflow forecasts, computes simple storage indices, and exposes read-only views for consumers.
- deficit-payouts: Manages policy registrations and triggers payouts when reported allocation shortfalls occur relative to declared demand.

Note: There are no cross-contract calls or traits. Each contract is self-contained by design.

## Rationale

Traditional parametric drought insurance often relies on precipitation or streamflow indices. For irrigated agriculture that depends on a managed reservoir, the storage level and forecasted inflows can better represent water availability. This system separates concerns:

- storage-oracle provides structured on-chain storage and inflow index values updated by an authorized account.
- deficit-payouts provides a minimal, rules-based payout mechanism tied to reported allocation shortfalls for registered policyholders.

## Contract Summaries

### storage-oracle

- Maintains current storage, capacity, and computed storage index (0–10000 basis points).
- Stores optional short-term inflow forecasts and a derived inflow index (basis points).
- Allows an owner/oracle to update storage and forecast values.
- Keeps a ring buffer of the last N daily observations for lightweight history.
- Read-only getters expose the latest values and simple aggregates.

Key data:

- storage-bp: storage as basis points of capacity (0–10000)
- inflow-forecast: forecast value in cubic meters per day (u128)
- observations: rolling window of recent entries for quick trend checks

### deficit-payouts

- Users register a policy with a chosen coverage limit and a per-claim cap.
- A claim is eligible when a reported allocation is less than demand.
- The payout equals min(per-claim cap, limit remaining, demand - allocation) multiplied by a configurable payout-multiplier (basis points) to scale indemnity.
- Policies are account-scoped; one active policy per principal is supported.
- Contract owner can fund and withdraw from the insurer pool; claims debit the pool.

Key data:

- insurer-pool: u128 balance held by the contract
- policies: map from principal -> policy record {limit, remaining, per-claim-cap, active}
- claims: list/map of past claims with results for auditability

## Safety and Simplicity

- No external calls or traits; all logic is local and deterministic.
- Authorization is minimal: owner/oracle roles for mutation endpoints.
- Arithmetic uses checked helpers to avoid under/overflow.

## Development

Prerequisites: Clarinet installed and available on PATH.

Common commands:

- clarinet check — Lints and type-checks all contracts
- clarinet console — Local console REPL for manual calls
- clarinet test — Run JavaScript/TypeScript tests (if any)

Project structure:

- contracts/ — Clarity source files (.clar)
- settings/ — Network configuration files
- tests/ — Testing scaffolding

## Usage (Examples)

Replace tx-sender with the desired principal when testing in console.

- storage-oracle: set storage and capacity, then compute an index
- deficit-payouts: register policy, fund pool, file claim, inspect results

## Assumptions and Limits

- Storage index is a simple linear basis-point ratio; real deployments may use curves.
- Inflow forecast is a single scalar; ensembles or distributions can replace it later.
- deficit-payouts trusts submitted demand/allocation figures; in practice this would be driven by governance-accepted data feeds.

## License

MIT
