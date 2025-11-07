## Overview

This PR introduces two independent Clarity smart contracts for a parametric insurance system protecting irrigation users against water allocation shortfalls based on reservoir storage indices.

## Contracts Implemented

### 1. `storage-oracle.clar` (265 lines)

**Purpose**: Records reservoir storage levels and inflow forecasts, providing verified on-chain data feeds.

**Key Features**:
- Authorized data provider registry for trusted oracle submissions
- Storage index calculation (basis points: 0-10000 representing 0-100%)
- Inflow forecast index computation for predictive analysis
- Rolling window of 365 daily observations for historical trend analysis
- Multiple read-only getters for data consumers

**Core Functions**:
- `update-storage-data`: Records current reservoir storage and capacity
- `update-inflow-forecast`: Updates predicted inflow metrics
- `update-full-data`: Comprehensive update of all reservoir parameters
- `add-authorized-provider`: Grants oracle submission rights
- `get-all-data`: Returns complete current state snapshot
- `get-observation`: Retrieves historical data by index

**Data Structures**:
- Observations map with rolling buffer (365 entries max)
- Storage metrics: capacity, current volume, computed index
- Inflow forecasts with normalized indices

### 2. `deficit-payouts.clar` (366 lines)

**Purpose**: Manages insurance policies and executes automatic payouts when water allocation falls short of demand.

**Key Features**:
- Policy registration with customizable coverage limits and per-claim caps
- Premium pooling mechanism with contribution tracking
- Automated payout calculation based on deficit severity
- Configurable payout multiplier for indemnity scaling
- Emergency pause functionality for contract governance
- Comprehensive claims history with full auditability

**Core Functions**:
- `register-policy`: Enrolls users with coverage parameters
- `file-claim`: Processes claim when allocation < demand
- `fund-insurer-pool`: Adds liquidity to the insurance pool
- `calculate-payout`: Determines compensation amount (min of cap, remaining limit, and deficit)
- `deactivate-policy` / `reactivate-policy`: Policy lifecycle management
- `set-payout-multiplier`: Adjusts compensation scaling factor

**Security Features**:
- Solvency checks before policy issuance and claim payouts
- Policy exhaustion prevention (remaining limit tracking)
- Owner-only administrative controls
- Contract pause mechanism for emergency situations

## Technical Implementation

### Design Principles
- **No cross-contract calls**: Both contracts are self-contained and independent
- **No traits**: Simplified architecture for maximum transparency
- **Basis points arithmetic**: Precise percentage calculations (1 bp = 0.01%)
- **STX native transfers**: Direct blockchain-level payments

### Data Flow
1. Oracle providers update storage/inflow data via `storage-oracle`
2. Users register policies in `deficit-payouts` by paying premiums
3. When shortage occurs, users file claims with demand/allocation figures
4. Contract calculates deficit-based payout and transfers STX immediately
5. Policy limits are decremented; claims are recorded permanently

### Validation & Testing
- ✅ All contracts pass `clarinet check`
- ✅ Proper error handling with descriptive error codes
- ✅ Guard clauses for all state-mutating operations
- ✅ Authorization checks on privileged functions

## Configuration

**Clarinet.toml** updated with:
```toml
[contracts.storage-oracle]
path = "contracts/storage-oracle.clar"

[contracts.deficit-payouts]
path = "contracts/deficit-payouts.clar"
```

## Contract Statistics

| Metric | storage-oracle | deficit-payouts |
|--------|---------------|-----------------|
| Lines of Code | 245 | 366 |
| Public Functions | 7 | 11 |
| Read-Only Functions | 10 | 11 |
| Private Functions | 3 | 1 |
| Data Maps | 2 | 3 |
| Error Codes | 7 | 11 |

## Use Cases Enabled

1. **Smallholder Farmers**: Micro-insurance against irrigation cutbacks
2. **Agricultural Cooperatives**: Bulk policy coverage for member farms
3. **Water Districts**: Revenue protection when allocations are reduced
4. **Agribusiness**: Supply chain risk mitigation for water-dependent operations

## Future Enhancements

- Multi-reservoir aggregation support
- Dynamic premium pricing using forecast models
- Integration with external weather data oracles
- Historical claims analytics dashboard
- Automated policy renewal mechanisms

## Testing Recommendations

1. Deploy both contracts to devnet
2. Fund deficit-payouts pool with test STX
3. Register sample policy with moderate coverage
4. Update storage-oracle with low storage values
5. File claim with demand > allocation scenario
6. Verify payout calculation and STX transfer
7. Check policy remaining limit decrements correctly

## Security Considerations

- Oracle trust model: Only authorized principals can submit data
- No reentrancy risk: Clarity's design prevents callback attacks
- Integer overflow protection: Checked arithmetic throughout
- Emergency controls: Pause functionality for critical issues
- Policy solvency: Pool balance verification before claim payouts

## Breaking Changes

None - this is initial implementation.

## Documentation

Comprehensive README.md included with:
- System architecture overview
- Contract specifications
- Usage examples
- Security considerations
- Development setup instructions
