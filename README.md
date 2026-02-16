# ContributionChain

A philanthropic contribution voting protocol built on the Stacks blockchain, enabling community-driven cause allocation with transparent fund routing and impact tracking through oracle integration.

## Overview

ContributionChain is a decentralized smart contract platform that democratizes philanthropy by allowing community members to propose charitable causes, vote on initiatives, contribute funds transparently, and track real-world impact through authorized oracles. Built with Clarity on Stacks, it ensures transparency, accountability, and community governance in charitable giving.

## Features

- **Decentralized Cause Creation**: Any user can propose new charitable causes with target funding amounts and designated recipients
- **Community Voting System**: Weighted voting mechanism to signal community support for causes
- **Transparent Fund Management**: All contributions are tracked on-chain with full transparency
- **Minimum Contribution Threshold**: 1 STX minimum to ensure meaningful participation
- **Secure Fund Disbursement**: Only cause creators or contract owners can disburse funds to designated recipients
- **Impact Tracking**: Authorized oracles can submit verified impact reports for funded causes
- **Oracle Authorization System**: Contract owner can manage which principals are authorized to report impact
- **Multiple Cause States**: Active, disbursed, and closed states for lifecycle management
- **Comprehensive Query Interface**: Read-only functions for transparent access to all contract data

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3.0
- **Minimum Contribution**: 1,000,000 micro-STX (1 STX)
- **Contract Version**: 1.0.0

### Data Structures

**Causes**
- Title (max 100 characters)
- Description (max 500 characters)
- Creator principal
- Target and current amount
- Vote count
- Status (active/disbursed/closed)
- Creation block height
- Recipient principal

**Votes**
- Cause ID and voter principal
- Vote weight
- Timestamp (block height)

**Contributions**
- Cause ID and contributor principal
- Total amount contributed
- Last contribution timestamp

**Impact Reports**
- Cause ID and report ID
- Reporter principal (authorized oracle)
- Impact score
- Description (max 500 characters)
- Timestamp and verification status

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ContributionChain
```

2. Navigate to the contract directory:
```bash
cd ContributionChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Cause

```clarity
(contract-call? .ContributionChain create-cause
  "Clean Water Initiative"
  "Provide clean water access to rural communities in developing regions"
  u100000000 ;; Target: 100 STX
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ;; Recipient address
)
```

### Voting for a Cause

```clarity
(contract-call? .ContributionChain vote-for-cause
  u0 ;; Cause ID
  u10 ;; Vote weight
)
```

### Contributing to a Cause

```clarity
(contract-call? .ContributionChain contribute-to-cause
  u0 ;; Cause ID
  u5000000 ;; Amount: 5 STX
)
```

### Disbursing Funds

```clarity
;; Only callable by cause creator or contract owner
(contract-call? .ContributionChain disburse-funds
  u0 ;; Cause ID
)
```

### Submitting Impact Reports

```clarity
;; Only callable by authorized oracles
(contract-call? .ContributionChain submit-impact-report
  u0 ;; Cause ID
  u85 ;; Impact score (0-100)
  "Successfully provided clean water to 500 families. Installation of 10 wells completed."
)
```

### Querying Cause Information

```clarity
(contract-call? .ContributionChain get-cause u0)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**initialize**
```clarity
(initialize)
```
Initializes the contract and sets the contract owner as an authorized oracle. Must be called by contract owner.

**add-oracle**
```clarity
(add-oracle (oracle principal))
```
Authorizes a principal to submit impact reports. Contract owner only.

**remove-oracle**
```clarity
(remove-oracle (oracle principal))
```
Revokes oracle authorization. Contract owner only.

#### Cause Management

**create-cause**
```clarity
(create-cause (title (string-ascii 100))
              (description (string-ascii 500))
              (target-amount uint)
              (recipient principal))
```
Creates a new charitable cause. Returns the cause ID.

**close-cause**
```clarity
(close-cause (cause-id uint))
```
Closes a cause, preventing further contributions. Callable by cause creator or contract owner.

#### Community Participation

**vote-for-cause**
```clarity
(vote-for-cause (cause-id uint) (weight uint))
```
Vote for a cause with specified weight. Each voter can only vote once per cause.

**contribute-to-cause**
```clarity
(contribute-to-cause (cause-id uint) (amount uint))
```
Contribute STX to a cause. Minimum contribution: 1 STX. Transfers STX to contract.

**disburse-funds**
```clarity
(disburse-funds (cause-id uint))
```
Disburses collected funds to the cause recipient. Callable by cause creator or contract owner. Updates cause status to "disbursed".

**submit-impact-report**
```clarity
(submit-impact-report (cause-id uint)
                       (impact-score uint)
                       (description (string-ascii 500)))
```
Submit verified impact report for a cause. Authorized oracles only.

### Read-Only Functions

**get-cause**
```clarity
(get-cause (cause-id uint))
```
Returns complete cause information.

**get-vote**
```clarity
(get-vote (cause-id uint) (voter principal))
```
Returns vote details for a specific voter on a cause.

**get-contribution**
```clarity
(get-contribution (cause-id uint) (contributor principal))
```
Returns contribution details for a specific contributor.

**get-impact-report**
```clarity
(get-impact-report (cause-id uint) (report-id uint))
```
Returns a specific impact report.

**get-report-count**
```clarity
(get-report-count (cause-id uint))
```
Returns total number of impact reports for a cause.

**is-authorized-oracle**
```clarity
(is-authorized-oracle (oracle principal))
```
Checks if a principal is an authorized oracle.

**get-contract-balance**
```clarity
(get-contract-balance)
```
Returns the total STX balance held by the contract.

**get-next-cause-id**
```clarity
(get-next-cause-id)
```
Returns the next available cause ID.

**get-contract-owner**
```clarity
(get-contract-owner)
```
Returns the contract owner principal.

## Deployment Guide

### Devnet Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract
```

3. Initialize the contract:
```clarity
(contract-call? .ContributionChain initialize)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Initialize the contract after deployment

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Initialize the contract and configure authorized oracles

5. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Access Control

- **Contract Owner Privileges**: Can initialize contract, manage oracles, disburse funds from any cause, and close any cause
- **Cause Creator Privileges**: Can disburse funds from their own causes and close their own causes
- **Oracle Privileges**: Can submit verified impact reports
- **User Privileges**: Can create causes, vote, and contribute to active causes

### Security Considerations

1. **Fund Safety**: All contributions are held by the contract until disbursed by authorized parties
2. **Minimum Contribution**: 1 STX minimum prevents spam and ensures meaningful participation
3. **One Vote Per User**: Prevents vote manipulation through the already-voted check
4. **State Validation**: Functions verify cause status before allowing operations
5. **Authorization Checks**: Critical functions require proper authorization
6. **No Fund Withdrawal**: Contributors cannot withdraw funds once contributed; funds can only be disbursed to designated recipients

### Best Practices

- Always verify cause details and recipient addresses before contributing
- Monitor impact reports to ensure accountability
- Contract owner should carefully vet oracles before authorization
- Regular auditing of contract balance and cause states recommended
- Test all operations on devnet/testnet before mainnet use

### Known Limitations

- Contributors cannot withdraw their contributions once made
- Cause creators cannot modify cause details after creation
- No built-in dispute resolution mechanism
- Impact score interpretation is left to oracle discretion
- No automatic fund disbursement based on target achievement

## Error Codes

- `u100`: ERR-NOT-AUTHORIZED - Caller lacks required authorization
- `u101`: ERR-CAUSE-NOT-FOUND - Specified cause does not exist
- `u102`: ERR-INVALID-AMOUNT - Amount is zero or below minimum
- `u103`: ERR-ALREADY-VOTED - User has already voted on this cause
- `u104`: ERR-CAUSE-NOT-ACTIVE - Cause is not in active status
- `u105`: ERR-INSUFFICIENT-FUNDS - No funds available for operation
- `u106`: ERR-ALREADY-EXISTS - Entity already exists
- `u107`: ERR-INVALID-STATUS - Invalid status for operation

## Contributing

Contributions are welcome. Please ensure all code changes include appropriate tests and documentation updates.

## License

This project is provided as-is for educational and philanthropic purposes.

## Support

For issues, questions, or contributions, please refer to the project repository.
