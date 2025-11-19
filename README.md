
A blockchain-based system designed to eliminate redundant humanitarian aid efforts through transparent, real-time coordination between non-governmental organizations.

## Problem Statement

Multiple NGOs often unknowingly deploy resources to the same locations, causing inefficiencies and gaps in underserved areas. This system creates a shared, tamper-proof ledger of ongoing aid operations to optimize resource allocation.

## Core Functionality

### Aid Operation Registry
Organizations register their active projects with location data, beneficiary counts, resource types, and operational timeframes. Each entry includes verification status and completion tracking.

### Resource Allocation Tracking
Real-time visibility into deployed resources prevents overlap. NGOs can see which regions receive assistance, what type of aid is being distributed, and when operations conclude.

### Coordination Zones
Geographic areas are defined as coordination zones where NGOs can claim operational periods. This prevents simultaneous deployments and enables sequential planning.

### Transparency Dashboard
All registered organizations can query live data about active operations, historical distributions, and resource utilization patterns across regions.

## Technical Architecture

Built entirely in Clarity smart contract language for the Stacks blockchain. The contract maintains:

- Operation records with unique identifiers
- NGO registration and verification system
- Geographic zone management
- Resource type categorization
- Temporal coordination (start/end dates)
- Beneficiary impact metrics

## Data Security

All sensitive beneficiary information is stored as hashed values. Only operational metadata (locations, resource types, quantities) is publicly visible to maintain privacy while ensuring coordination effectiveness.

## Usage

Organizations register once, then submit operation details before deployment. The system validates against existing operations in the same zone during overlapping timeframes and either approves or suggests alternative coordination.

## Development

This project uses Clarinet for local development and testing.

```bash
# Check contract syntax
clarinet check

# Run tests
npm test
```

## License

MIT
