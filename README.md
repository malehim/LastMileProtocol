# LastMileProtocol

Urban mobility protocol tokenizing short-distance transport solutions, electric personal vehicle adoption, and shared transit infrastructure proliferation indicators on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [Error Codes](#error-codes)
- [License](#license)

## Overview

LastMileProtocol is a decentralized protocol built on the Stacks blockchain that incentivizes sustainable urban mobility through tokenization. The protocol tracks electric personal vehicle usage, manages charging and docking station infrastructure, and rewards users for eco-friendly transportation choices.

The protocol introduces the MILE token as its primary utility token and mobility-pass NFTs for subscription-based access to the transportation network.

## Features

### Token Economics
- **MILE Token**: Fungible utility token (SIP-010 compatible) for protocol transactions and rewards
- **Mobility Pass NFT**: Non-fungible tokens representing subscription passes with configurable ride counts
- **Earn-to-Ride**: Users earn MILE tokens based on distance traveled (100 tokens per kilometer)

### Vehicle Management
- Support for multiple electric vehicle types:
  - E-Scooters
  - E-Bikes
  - E-Skateboards
  - Shared Transit vehicles
- Vehicle registration and tracking
- Per-vehicle statistics (distance, rides completed)

### Infrastructure Management
- Charging and docking station registry
- Station capacity and availability tracking
- Zone-based infrastructure indexing
- Real-time slot management

### Ride Tracking
- Start and end ride functionality
- Distance-based reward calculation
- Active ride monitoring
- Station-to-station journey tracking

### Analytics and Scoring
- Electric vehicle adoption score
- Infrastructure proliferation index
- User green score tracking
- Protocol-wide statistics

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Name | LastMile Protocol Token |
| Token Symbol | MILE |
| Decimals | 6 |
| Max Supply | 1,000,000,000,000 (1 trillion) |
| Tokens per KM | 100 MILE |
| Base Ride Cost | 50 MILE |
| Pass Validity | ~30 days (4,320 blocks) |

### Vehicle Type Constants

| Type | ID |
|------|-----|
| E-Scooter | 1 |
| E-Bike | 2 |
| E-Skateboard | 3 |
| Shared Transit | 4 |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) - For deployment
- Node.js 16+ (for testing frameworks)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/LastMileProtocol.git
cd LastMileProtocol
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Linux/Windows
# Download from https://github.com/hirosystems/clarinet/releases
```

3. Verify installation:
```bash
clarinet --version
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register a Vehicle

```clarity
;; Register an e-scooter (type 1)
(contract-call? .LastMileProtocol register-vehicle u1)

;; Register an e-bike (type 2)
(contract-call? .LastMileProtocol register-vehicle u2)
```

### Start and End a Ride

```clarity
;; Start a ride with vehicle ID 1 from station ID 1
(contract-call? .LastMileProtocol start-ride u1 u1)

;; End the ride at station 2, traveled 2500 meters
(contract-call? .LastMileProtocol end-ride u2 u2500)
;; Returns: { rewards: u250, distance: u2500 }
```

### Purchase a Mobility Pass

```clarity
;; Purchase a pass with 20 rides (costs 1000 MILE tokens)
(contract-call? .LastMileProtocol purchase-mobility-pass u1 u20)
```

### Transfer MILE Tokens

```clarity
;; Transfer 1000 MILE tokens
(contract-call? .LastMileProtocol transfer u1000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 none)
```

### Query Functions

```clarity
;; Get user's token balance
(contract-call? .LastMileProtocol get-balance 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get protocol statistics
(contract-call? .LastMileProtocol get-protocol-stats)

;; Get user statistics
(contract-call? .LastMileProtocol get-user-stats 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Check if user has valid mobility pass
(contract-call? .LastMileProtocol has-valid-pass 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1)
```

## Contract Functions

### Public Functions

| Function | Description | Access |
|----------|-------------|--------|
| `register-vehicle` | Register a new electric vehicle | Any user |
| `register-station` | Register a charging/docking station | Owner only |
| `start-ride` | Begin a ride session | Vehicle owner |
| `end-ride` | Complete ride and receive rewards | Active rider |
| `purchase-mobility-pass` | Buy a subscription pass NFT | Any user |
| `transfer` | Transfer MILE tokens | Token holder |
| `update-zone-infrastructure` | Update zone infrastructure data | Owner only |
| `mint-tokens` | Mint new MILE tokens | Owner only |
| `set-protocol-paused` | Pause/unpause the protocol | Owner only |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-balance` | Get MILE token balance for an account |
| `get-total-supply` | Get total MILE token supply |
| `get-name` | Get token name |
| `get-symbol` | Get token symbol (MILE) |
| `get-decimals` | Get token decimals (6) |
| `get-vehicle` | Get vehicle details by ID |
| `get-station` | Get station details by ID |
| `get-user-stats` | Get user statistics |
| `get-active-ride` | Get user's active ride details |
| `get-mobility-pass` | Get mobility pass details |
| `get-protocol-stats` | Get protocol-wide statistics |
| `get-zone-infrastructure` | Get zone infrastructure data |
| `has-valid-pass` | Check if user has valid mobility pass |
| `get-user-vehicles` | Get list of user's vehicle IDs |
| `is-protocol-paused` | Check if protocol is paused |

## Data Structures

### Vehicle Record
```clarity
{
    owner: principal,
    vehicle-type: uint,
    total-distance: uint,
    total-rides: uint,
    is-active: bool,
    registered-at: uint
}
```

### Station Record
```clarity
{
    operator: principal,
    location-hash: (buff 32),
    station-type: uint,
    capacity: uint,
    available-slots: uint,
    is-operational: bool
}
```

### User Statistics
```clarity
{
    total-rides: uint,
    total-distance: uint,
    total-rewards-earned: uint,
    green-score: uint
}
```

### Mobility Pass
```clarity
{
    owner: principal,
    pass-type: uint,
    issued-at: uint,
    expires-at: uint,
    rides-remaining: uint
}
```

### Zone Infrastructure
```clarity
{
    station-count: uint,
    vehicle-count: uint,
    total-rides: uint,
    infrastructure-index: uint
}
```

## Deployment Guide

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[project]
name = "LastMileProtocol"

[[project.contracts]]
path = "contracts/LastMileProtocol.clar"
```

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Review all contract functions and permissions
3. Generate mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

4. Apply deployment with your wallet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Mint initial token supply for protocol operations:
```clarity
(contract-call? .LastMileProtocol mint-tokens u100000000000 'SP_TREASURY_ADDRESS)
```

2. Register initial charging stations:
```clarity
(contract-call? .LastMileProtocol register-station u1 0x... u1 u10)
```

3. Initialize zone infrastructure data as needed.

## Security Notes

### Access Control
- **Owner-only functions**: `register-station`, `update-zone-infrastructure`, `mint-tokens`, `set-protocol-paused`
- **Token transfers**: Sender must be `tx-sender` to prevent unauthorized transfers
- **Vehicle operations**: Only vehicle owners can start rides with their vehicles

### Protocol Safeguards
- **Pause mechanism**: Protocol can be paused by owner in case of emergencies
- **Supply cap**: Maximum token supply of 1 trillion MILE tokens enforced
- **Zero-address protection**: Transfers to contract address are blocked
- **Vehicle registration limit**: Users limited to 10 vehicles per address
- **Input validation**: All vehicle types and amounts are validated

### Best Practices
- Always verify transaction parameters before signing
- Monitor your active rides and complete them to receive rewards
- Keep track of mobility pass expiration dates
- Regularly check protocol pause status before transactions

### Audit Recommendations
- Conduct third-party security audit before mainnet deployment
- Review all owner privileges and consider multi-sig implementation
- Test all edge cases in ride start/end scenarios
- Verify reward calculation accuracy across different distance values

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u102 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u103 | ERR-VEHICLE-NOT-FOUND | Vehicle ID does not exist |
| u104 | ERR-VEHICLE-ALREADY-REGISTERED | Vehicle registration limit reached |
| u105 | ERR-INVALID-VEHICLE-TYPE | Unsupported vehicle type |
| u106 | ERR-STATION-NOT-FOUND | Station ID does not exist |
| u107 | ERR-STATION-ALREADY-EXISTS | Station ID already registered |
| u108 | ERR-RIDE-NOT-ACTIVE | No active ride for user |
| u109 | ERR-RIDE-ALREADY-ACTIVE | User already has an active ride |
| u110 | ERR-PASS-NOT-FOUND | Mobility pass not found |
| u111 | ERR-PASS-EXPIRED | Mobility pass has expired |
| u112 | ERR-ZERO-ADDRESS | Invalid zero/contract address |

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions, issues, or contributions, please open an issue on the project repository.
