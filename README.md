# Smart Reservoir Index Insurance

## Overview

Smart Reservoir Index Insurance is a blockchain-based parametric insurance system designed to protect irrigation users against water allocation shortfalls. By leveraging real-time reservoir storage data and inflow forecasts, the system automatically triggers compensation payouts when predetermined thresholds are breached, eliminating the need for traditional claims processing.

## Concept

Traditional irrigation insurance requires extensive documentation and time-consuming claims verification. This smart contract solution revolutionizes agricultural water risk management by:

- **Automating Coverage**: Insurance policies are encoded directly into smart contracts
- **Transparent Triggers**: Payouts activate automatically based on verifiable reservoir metrics
- **Instant Settlements**: No claims adjusters, no paperwork—just immediate compensation
- **Data-Driven**: Utilizes oracle-fed storage levels and inflow forecasts for objective decision-making

## System Architecture

The system consists of two primary smart contracts:

### 1. Storage Oracle Contract
**Purpose**: Integrates and validates reservoir storage levels and inflow forecasts

**Key Functions**:
- Records daily reservoir storage measurements
- Ingests meteorological inflow forecasts
- Maintains historical data for trend analysis
- Provides verified data feeds to the payout contract

### 2. Deficit Payouts Contract
**Purpose**: Manages insurance policies and executes automatic payouts

**Key Functions**:
- Registers irrigation users and their coverage parameters
- Monitors storage levels against policy thresholds
- Calculates proportional payouts based on deficit severity
- Executes instant compensation when conditions are met

## How It Works

1. **Policy Enrollment**: Irrigation users purchase coverage by defining:
   - Coverage amount (maximum payout)
   - Trigger threshold (percentage of normal allocation)
   - Premium payment

2. **Data Monitoring**: The storage oracle continuously:
   - Receives updates from authorized data providers
   - Validates storage measurements
   - Publishes verified metrics on-chain

3. **Automatic Activation**: When storage levels fall below policy thresholds:
   - The deficit payout contract detects the shortfall
   - Calculates compensation proportional to the deficit
   - Transfers funds directly to the affected user's wallet

4. **Transparency**: All transactions, data points, and policy terms are:
   - Immutably recorded on the blockchain
   - Publicly auditable
   - Verifiable by any stakeholder

## Use Cases

- **Small-Scale Farmers**: Protect against crop losses due to irrigation cutbacks
- **Agricultural Cooperatives**: Bulk coverage for member farmers
- **Water Districts**: Hedge against revenue losses from allocation reductions
- **Agribusiness**: Supply chain risk management for water-dependent operations

## Benefits

- **Speed**: Instant payouts eliminate month-long claims processes
- **Trust**: Blockchain immutability prevents disputes over terms or data
- **Efficiency**: No administrative overhead for claims verification
- **Accessibility**: Enables micro-insurance products for smallholder farmers
- **Scalability**: Can cover multiple reservoirs across entire watersheds

## Technical Stack

- **Blockchain**: Stacks (Bitcoin L2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Data Integration**: Oracle-based feeds from hydrological monitoring systems

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation
```bash
git clone <repository-url>
cd Smart-Reservoir-Index-Insurance
npm install
```

### Running Tests
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Contract Specifications

### Storage Oracle
- Maintains authorized data provider registry
- Enforces update frequency limits to prevent manipulation
- Stores rolling 365-day historical data
- Emits events for each data update

### Deficit Payouts
- Supports multiple concurrent policies per user
- Implements premium pooling for solvency
- Calculates payouts using predefined formulas
- Includes emergency pause functionality for contract governance

## Security Considerations

- **Oracle Trust**: Only authorized meteorological agencies can submit data
- **Solvency Checks**: Contract verifies sufficient reserves before issuing policies
- **Reentrancy Protection**: Clarity's design prevents reentrancy vulnerabilities
- **Admin Controls**: Limited to emergency pause—no ability to alter policy terms

## Future Enhancements

- Multi-reservoir coverage aggregation
- Dynamic premium pricing based on forecast models
- Integration with weather derivatives for comprehensive risk management
- Mobile app for real-time policy monitoring

## License

MIT License

## Contact

For questions, proposals, or collaborations, please open an issue in this repository.
