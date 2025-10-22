# CircuitVault Protocol

## Overview

**CircuitVault** is a decentralized resource distribution protocol built on the Stacks blockchain using Clarity smart contracts. It introduces a novel circuit-based mechanism for managing cyclical asset allocation with multi-validator endorsement, enabling trustless and transparent distribution of digital resources.

## Key Features

###  Circuit-Based Distribution
- Initialize resource distribution circuits with customizable stake amounts
- Automated tracking of circuit lifecycle and status
- Time-bound activation windows with configurable duration

###  Multi-Validator Endorsement System
- Decentralized validation through community endorsement
- Configurable validator thresholds for enhanced security
- Weighted endorsement mechanism for reputation-based governance

###  NFT Credentials
- Mint non-fungible circuit credentials upon successful completion
- Tiered credential system (Bronze, Silver, Gold, Platinum)
- Immutable on-chain proof of participation

###  Reputation Scoring
- Dynamic reputation calculation based on participation
- Global multiplier system for protocol-wide adjustments
- Historical activity tracking for participant profiles

###  Flexible Distribution Schedules
- Create custom distribution allocations
- Claim-based withdrawal system with expiry protection
- Support for multiple beneficiaries per circuit

## Architecture

### Core Components

**Tokens:**
- `nexus-token`: Fungible token for staking and distributions
- `circuit-credential`: NFT representing circuit completion

**Data Structures:**
- Circuit Registry: Stores all circuit metadata and status
- Participant Ledger: Tracks user stakes and reputation
- Validator Registry: Records endorsements and weights
- Distribution Schedule: Manages allocation claims

## Installation

```bash
# Clone the repository
git clone https://github.com/mercyy09/CircuitVault-Protocol.git
# Navigate to project directory
cd circuitvault

# Install Clarinet (if not already installed)
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.7.0/clarinet-linux-x64.tar.gz | tar xz
```

## Usage

### Initialize a Circuit

```clarity
(contract-call? .circuitvault initialize-circuit u5000000)
```

**Parameters:**
- `stake` (uint): Amount to stake (minimum: 1,000,000 micro-units)

**Returns:** Circuit ID

### Endorse a Circuit

```clarity
(contract-call? .circuitvault endorse-circuit u1)
```

**Parameters:**
- `circuit-id` (uint): The circuit to endorse

### Finalize Distribution

```clarity
(contract-call? .circuitvault finalize-distribution u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u2000000)
```

**Parameters:**
- `circuit-id` (uint): Target circuit
- `beneficiary` (principal): Recipient address
- `allocation` (uint): Distribution amount

### Claim Distribution

```clarity
(contract-call? .circuitvault claim-distribution u1)
```

**Parameters:**
- `distribution-id` (uint): The distribution to claim

## Configuration

### Protocol Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `minimum-stake` | 1,000,000 | Minimum stake required |
| `circuit-duration` | 144 blocks | ~24 hours |
| `validator-threshold` | 3 | Minimum endorsements |

### Administrator Functions

Only the protocol administrator can:
- Update protocol active status
- Adjust global reputation multiplier (50-200%)

## Read-Only Functions

Query protocol state without transactions:

```clarity
;; Get circuit details
(contract-call? .circuitvault get-circuit-details u1)

;; Get participant profile
(contract-call? .circuitvault get-participant-profile tx-sender)

;; Calculate reputation score
(contract-call? .circuitvault calculate-reputation-score tx-sender)

;; Get protocol metrics
(contract-call? .circuitvault get-protocol-metrics)

;; Verify circuit eligibility
(contract-call? .circuitvault verify-circuit-eligibility u1)
```

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-unauthorized` | Caller lacks permission |
| u101 | `err-insufficient-balance` | Insufficient token balance |
| u102 | `err-invalid-circuit` | Circuit doesn't meet criteria |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-not-found` | Resource not found |
| u105 | `err-circuit-locked` | Circuit is locked/expired |
| u106 | `err-invalid-amount` | Amount outside valid range |


## Security Considerations

- All functions validate caller permissions and circuit states
- Time-based locks prevent premature distribution claims
- Multi-validator threshold prevents single-point manipulation
- Stake amounts are transferred before circuit initialization
- Distribution amounts are validated against circuit stakes

## Roadmap

- [ ] Enhanced governance mechanisms
- [ ] Dynamic validator weighting algorithms
- [ ] Cross-circuit liquidity pools
- [ ] Advanced credential utility features
- [ ] Integration with external oracles