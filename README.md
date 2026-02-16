# SovRisk

On-chain sovereign risk instruments tracking political volatility and nation-state exposure

## Overview

SovRisk is a decentralized smart contract platform built on the Stacks blockchain that enables the creation, trading, and management of sovereign risk instruments. The platform allows users to track political volatility, create risk exposures for nation-states, and trade risk positions entirely on-chain using Clarity smart contracts.

## Features

- **Country Registry**: Register and track nation-states with ISO codes and volatility metrics
- **Volatility Tracking**: Real-time volatility scoring system (0-10,000 basis points) with historical data
- **Risk Instruments**: Create customizable sovereign risk instruments with defined exposure amounts, strike volatility, and expiration dates
- **Position Management**: Open and close positions in risk instruments with collateral backing
- **Collateral System**: Deposit and withdraw collateral to back risk positions
- **Historical Data**: Track volatility changes over time at specific block heights
- **Position Valuation**: Calculate position values based on volatility changes
- **Admin Controls**: Contract pause/unpause functionality for emergency situations

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0
- **Volatility Range**: 0-10,000 basis points (0-100%)
- **Data Storage**: On-chain maps for countries, instruments, positions, and volatility history

### Smart Contract Architecture

The contract uses the following data structures:

- **Countries Map**: Stores nation-state information (name, ISO code, volatility score, last update, active status)
- **Country ISO Lookup**: Quick lookup of country IDs by ISO code
- **Risk Instruments Map**: Tracks sovereign risk instruments with exposure details
- **User Positions Map**: Records user positions in instruments
- **Volatility History Map**: Historical volatility data at specific block heights
- **User Balances Map**: Collateral balances for each user

## Installation

### Prerequisites

- Node.js (v14 or higher)
- Clarinet CLI tool
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SovRisk
```

2. Navigate to the contract directory:
```bash
cd SovRisk_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Registering a Country

Only the contract owner can register countries:

```clarity
(contract-call? .SovRisk register-country
  "United States"
  "USA"
  u2500)  ;; 25% initial volatility
```

### Creating a Risk Instrument

Any user can create risk instruments for registered countries:

```clarity
(contract-call? .SovRisk create-instrument
  u1              ;; country-id
  "volatility-swap"
  u100000         ;; exposure amount
  u3000           ;; strike volatility (30%)
  u150000)        ;; expiry block height
```

### Managing Collateral

Deposit collateral before opening positions:

```clarity
;; Deposit collateral
(contract-call? .SovRisk deposit u50000)

;; Check balance
(contract-call? .SovRisk get-balance tx-sender)

;; Withdraw collateral
(contract-call? .SovRisk withdraw u10000)
```

### Opening and Closing Positions

```clarity
;; Open a position
(contract-call? .SovRisk open-position
  u1      ;; instrument-id
  u25000) ;; position-size

;; Calculate position value
(contract-call? .SovRisk calculate-position-value tx-sender u1)

;; Close the position
(contract-call? .SovRisk close-position u1)
```

### Querying Data

```clarity
;; Get country information
(contract-call? .SovRisk get-country u1)

;; Get country by ISO code
(contract-call? .SovRisk get-country-by-iso "USA")

;; Get current volatility
(contract-call? .SovRisk get-volatility u1)

;; Get instrument details
(contract-call? .SovRisk get-instrument u1)

;; Get user position
(contract-call? .SovRisk get-position <principal> u1)

;; Get historical volatility
(contract-call? .SovRisk get-historical-volatility u1 u100000)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**register-country**
- **Access**: Contract owner only
- **Parameters**: `name` (string-ascii 50), `iso-code` (string-ascii 3), `initial-volatility` (uint)
- **Returns**: `(response uint uint)` - Country ID on success
- **Description**: Registers a new nation-state in the system

**update-volatility**
- **Access**: Contract owner only
- **Parameters**: `country-id` (uint), `new-volatility` (uint)
- **Returns**: `(response bool uint)`
- **Description**: Updates the volatility score for a registered country

**pause-contract**
- **Access**: Contract owner only
- **Parameters**: None
- **Returns**: `(response bool uint)`
- **Description**: Pauses all trading operations

**unpause-contract**
- **Access**: Contract owner only
- **Parameters**: None
- **Returns**: `(response bool uint)`
- **Description**: Resumes trading operations

#### User Functions

**create-instrument**
- **Parameters**: `country-id` (uint), `instrument-type` (string-ascii 20), `exposure-amount` (uint), `strike-volatility` (uint), `expiry-height` (uint)
- **Returns**: `(response uint uint)` - Instrument ID on success
- **Description**: Creates a new sovereign risk instrument

**deposit**
- **Parameters**: `amount` (uint)
- **Returns**: `(response bool uint)`
- **Description**: Deposits collateral into the user's account

**withdraw**
- **Parameters**: `amount` (uint)
- **Returns**: `(response bool uint)`
- **Description**: Withdraws collateral from the user's account

**open-position**
- **Parameters**: `instrument-id` (uint), `position-size` (uint)
- **Returns**: `(response bool uint)`
- **Description**: Opens a position in a risk instrument

**close-position**
- **Parameters**: `instrument-id` (uint)
- **Returns**: `(response bool uint)`
- **Description**: Closes an existing position

### Read-Only Functions

**get-country**
- **Parameters**: `country-id` (uint)
- **Returns**: Country data or none
- **Description**: Retrieves country information by ID

**get-country-by-iso**
- **Parameters**: `iso-code` (string-ascii 3)
- **Returns**: Country ID mapping or none
- **Description**: Looks up country ID by ISO code

**get-volatility**
- **Parameters**: `country-id` (uint)
- **Returns**: `(response uint uint)`
- **Description**: Gets current volatility score for a country

**get-instrument**
- **Parameters**: `instrument-id` (uint)
- **Returns**: Instrument data or none
- **Description**: Retrieves risk instrument details

**get-position**
- **Parameters**: `user` (principal), `instrument-id` (uint)
- **Returns**: Position data or none
- **Description**: Gets user position information

**get-balance**
- **Parameters**: `user` (principal)
- **Returns**: Balance data
- **Description**: Retrieves user's collateral balance

**get-historical-volatility**
- **Parameters**: `country-id` (uint), `at-block-height` (uint)
- **Returns**: Historical volatility data or none
- **Description**: Gets volatility score at a specific block height

**is-paused**
- **Parameters**: None
- **Returns**: `(response bool uint)`
- **Description**: Checks if contract is paused

**calculate-position-value**
- **Parameters**: `user` (principal), `instrument-id` (uint)
- **Returns**: `(response {position-size, volatility-change, current-volatility, entry-volatility} uint)`
- **Description**: Calculates current position value based on volatility changes

## Error Codes

- **u100 (ERR_UNAUTHORIZED)**: Caller lacks required permissions
- **u101 (ERR_NOT_FOUND)**: Requested resource not found
- **u102 (ERR_INVALID_PARAMS)**: Invalid function parameters
- **u103 (ERR_ALREADY_EXISTS)**: Resource already exists
- **u104 (ERR_INSUFFICIENT_BALANCE)**: Insufficient collateral balance
- **u105 (ERR_INVALID_POSITION)**: Position is invalid or expired

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet in Clarinet:
```bash
clarinet integrate
```

2. Deploy to testnet:
```bash
clarinet deployments apply --deployment=Testnet
```

3. Verify deployment:
```bash
clarinet deployments check --deployment=Testnet
```

### Mainnet Deployment

1. Update the deployment configuration in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments apply --deployment=Mainnet
```

3. Verify the contract on the Stacks Explorer

## Security Notes

### Access Control

- **Owner-Only Functions**: Country registration, volatility updates, and contract pause/unpause operations are restricted to the contract owner
- **Contract Owner**: Set at deployment time via `tx-sender` constant

### Best Practices

1. **Collateral Management**: Always maintain sufficient collateral before opening positions
2. **Expiry Checks**: Verify instrument expiry heights before opening positions
3. **Volatility Validation**: All volatility scores are constrained to 0-10,000 basis points
4. **Position Monitoring**: Regularly check position values using `calculate-position-value`
5. **Emergency Controls**: Contract owner can pause operations in case of emergencies

### Known Limitations

- Volatility updates are manual and require owner intervention
- No automated settlement mechanism for expired instruments
- Position closure does not automatically calculate or distribute profits
- Collateral is managed as simple balances without token transfers
- No oracle integration for external volatility data

### Audit Status

This contract has not been professionally audited. Users should exercise caution and conduct their own security review before using in production.

## Development

### Running Tests

```bash
cd SovRisk_contract
clarinet test
```

### Local Development

Start a local Clarinet console:
```bash
clarinet console
```

### Contract Analysis

Run static analysis:
```bash
clarinet check
```

## License

Please refer to the LICENSE file in the repository.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Contact

For questions or support, please open an issue in the repository.
