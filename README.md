# DelegateChain

Remote delegation protocol for distributed shareholder participation on the Stacks blockchain.

## Overview

DelegateChain is a Clarity smart contract that enables shareholders to delegate their voting power to other participants, create governance proposals, and vote on them with delegated authority. This protocol facilitates distributed decision-making by allowing shareholders to either participate directly or delegate their voting rights to trusted representatives.

## Features

- **Stake Registration**: Shareholders can register and update their voting stakes
- **Flexible Delegation**: Delegate voting power to any other participant
- **Delegation Revocation**: Reclaim voting power at any time
- **Proposal Creation**: Create governance proposals with custom titles, descriptions, and voting durations
- **Democratic Voting**: Vote on active proposals with personal and delegated voting power
- **Vote Tracking**: Comprehensive tracking of who voted on which proposals
- **Proposal Lifecycle Management**: Automatic handling of proposal activation and closure
- **Transparent Results**: Query proposal outcomes and voting statistics

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3.0
- **Contract Name**: DelegateChain
- **Version**: 1.0.0

### Contract Architecture

The contract uses the following data structures:

- **shareholder-stakes**: Maps principals to their voting stakes
- **delegations**: Tracks delegation relationships (delegator -> delegate)
- **delegated-power**: Tracks total delegated power received by each delegate
- **proposals**: Stores all proposal information including votes and status
- **votes**: Records individual voting participation

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DelegateChain
```

2. Navigate to the contract directory:
```bash
cd DelegateChain_contract
```

3. Verify the contract:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Registering Your Stake

Before participating in governance, shareholders must register their voting stake:

```clarity
(contract-call? .DelegateChain register-stake u1000)
```

This registers 1000 voting power units for the caller.

### Delegating Voting Power

Delegate your voting power to another principal:

```clarity
(contract-call? .DelegateChain delegate-to 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Revoking Delegation

Reclaim your voting power:

```clarity
(contract-call? .DelegateChain revoke-delegation)
```

### Creating a Proposal

Create a new governance proposal:

```clarity
(contract-call? .DelegateChain create-proposal
    "Budget Allocation Q1"
    u"Proposal to allocate 50% of treasury to development, 30% to marketing, and 20% to reserves"
    u1440) ;; Duration in blocks (approximately 10 days)
```

### Voting on a Proposal

Vote in favor of a proposal:

```clarity
(contract-call? .DelegateChain vote u1 true)
```

Vote against a proposal:

```clarity
(contract-call? .DelegateChain vote u1 false)
```

### Closing a Proposal

After the voting period ends, close the proposal:

```clarity
(contract-call? .DelegateChain close-proposal u1)
```

### Querying Information

Check your total voting power (own stake + delegated power):

```clarity
(contract-call? .DelegateChain get-total-voting-power tx-sender)
```

View proposal details:

```clarity
(contract-call? .DelegateChain get-proposal u1)
```

Check proposal results:

```clarity
(contract-call? .DelegateChain get-proposal-result u1)
```

## Contract Functions Documentation

### Public Functions

#### `register-stake`
```clarity
(define-public (register-stake (amount uint)) (response bool uint))
```
Registers or updates a shareholder's voting stake.

- **Parameters**: `amount` - The voting power to register (must be > 0)
- **Returns**: `(ok true)` on success
- **Errors**: `err-invalid-delegation` (u105) if amount is 0

#### `delegate-to`
```clarity
(define-public (delegate-to (delegate principal)) (response bool uint))
```
Delegates voting power to another principal.

- **Parameters**: `delegate` - The principal to delegate voting power to
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-unauthorized` (u104) if caller has no stake
  - `err-invalid-delegation` (u105) if trying to delegate to self

#### `revoke-delegation`
```clarity
(define-public (revoke-delegation) (response bool uint))
```
Removes delegation and reclaims voting power.

- **Returns**: `(ok true)` on success
- **Errors**: `err-not-found` (u101) if no active delegation exists

#### `create-proposal`
```clarity
(define-public (create-proposal (title (string-ascii 100)) (description (string-utf8 500)) (duration uint)) (response uint uint))
```
Creates a new governance proposal.

- **Parameters**:
  - `title` - Proposal title (max 100 ASCII characters)
  - `description` - Proposal description (max 500 UTF-8 characters)
  - `duration` - Voting duration in blocks
- **Returns**: Proposal ID on success
- **Errors**:
  - `err-unauthorized` (u104) if caller has no voting power
  - `err-invalid-delegation` (u105) if duration is 0

#### `vote`
```clarity
(define-public (vote (proposal-id uint) (support bool)) (response bool uint))
```
Casts a vote on an active proposal.

- **Parameters**:
  - `proposal-id` - The ID of the proposal to vote on
  - `support` - `true` to vote for, `false` to vote against
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-not-found` (u101) if proposal doesn't exist
  - `err-unauthorized` (u104) if voter has no voting power
  - `err-already-voted` (u102) if voter already voted on this proposal
  - `err-proposal-inactive` (u103) if proposal is not active
  - `err-proposal-expired` (u106) if voting period has ended

#### `close-proposal`
```clarity
(define-public (close-proposal (proposal-id uint)) (response bool uint))
```
Closes a proposal after its voting period has ended.

- **Parameters**: `proposal-id` - The ID of the proposal to close
- **Returns**: `(ok true)` on success
- **Errors**:
  - `err-not-found` (u101) if proposal doesn't exist
  - `err-proposal-inactive` (u103) if proposal is already closed
  - `err-proposal-active` (u107) if voting period hasn't ended yet

### Read-Only Functions

#### `get-stake`
```clarity
(define-read-only (get-stake (shareholder principal)) uint)
```
Returns the voting stake of a shareholder.

#### `get-delegation`
```clarity
(define-read-only (get-delegation (delegator principal)) (optional principal))
```
Returns the delegate of a shareholder, if any.

#### `get-delegated-power`
```clarity
(define-read-only (get-delegated-power (delegate principal)) uint)
```
Returns the total delegated power received by a delegate.

#### `get-total-voting-power`
```clarity
(define-read-only (get-total-voting-power (shareholder principal)) uint)
```
Returns the total voting power available to a shareholder (own stake + delegated power, excluding stake if delegated).

#### `get-proposal`
```clarity
(define-read-only (get-proposal (proposal-id uint)) (optional proposal-data))
```
Returns complete proposal information.

#### `has-voted`
```clarity
(define-read-only (has-voted (proposal-id uint) (voter principal)) bool)
```
Checks if a voter has already voted on a proposal.

#### `get-proposal-count`
```clarity
(define-read-only (get-proposal-count) uint)
```
Returns the total number of proposals created.

#### `get-proposal-result`
```clarity
(define-read-only (get-proposal-result (proposal-id uint)) (response bool uint))
```
Returns whether votes-for exceeds votes-against for a proposal.

## Deployment Guide

### Using Clarinet

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[contracts.DelegateChain]
path = 'contracts/DelegateChain.clar'
clarity_version = 3
epoch = 'latest'
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

### Manual Deployment

1. Use the [Stacks Explorer](https://explorer.stacks.co/sandbox/deploy) sandbox
2. Paste the contract code from `contracts/DelegateChain.clar`
3. Deploy with your Stacks wallet
4. Save the contract address for future interactions

## Security Notes

### Key Security Features

1. **Authorization Checks**: All critical functions verify caller permissions
2. **Double-Vote Prevention**: Voters cannot vote multiple times on the same proposal
3. **Delegation Validation**: Cannot delegate to self; proper delegation chain management
4. **Proposal State Management**: Strict state transitions prevent unauthorized modifications
5. **Temporal Security**: Time-based checks ensure proposals follow proper lifecycle

### Important Considerations

- **Voting Power Calculation**: When a shareholder delegates their stake, they lose access to their own voting power but retain any power delegated to them
- **Delegation Chain**: The contract does not support transitive delegation (A -> B -> C). Delegation is direct only
- **Proposal Timing**: Ensure sufficient duration for meaningful participation when creating proposals
- **Irreversible Votes**: Once cast, votes cannot be changed or withdrawn
- **No Quorum Requirements**: Proposals do not have minimum participation thresholds
- **Manual Closure**: Proposals must be manually closed after the voting period ends

### Best Practices

1. **Register Stakes Early**: Register your voting stake before attempting to create proposals or vote
2. **Verify Delegation**: Check your delegation status before voting to ensure your power is properly allocated
3. **Monitor Proposal Timing**: Track block heights to ensure you vote before proposals expire
4. **Review Before Voting**: Carefully review proposal details before casting votes
5. **Close Expired Proposals**: Help maintain contract state by closing proposals that have ended

## Error Codes

- `u100` - `err-owner-only`: Action requires contract owner privileges
- `u101` - `err-not-found`: Requested resource does not exist
- `u102` - `err-already-voted`: Voter has already voted on this proposal
- `u103` - `err-proposal-inactive`: Proposal is not active
- `u104` - `err-unauthorized`: Caller lacks necessary permissions or voting power
- `u105` - `err-invalid-delegation`: Invalid delegation parameters
- `u106` - `err-proposal-expired`: Voting period has ended
- `u107` - `err-proposal-active`: Proposal is still active (cannot be closed yet)

## License

This project is provided as-is for use on the Stacks blockchain.

## Support

For issues, questions, or contributions, please refer to the project repository.
