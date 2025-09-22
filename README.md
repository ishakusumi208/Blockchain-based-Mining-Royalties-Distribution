# ⛏️ Blockchain-based Mining Royalties Distribution

A comprehensive Clarity smart contract for managing mining pool royalties distribution on the Stacks blockchain. This contract enables transparent and automated distribution of mining revenues among stakeholders.

## 🌟 Features

- 🏊‍♂️ **Mining Pool Management**: Create and manage multiple mining pools
- 💰 **Automated Revenue Distribution**: Fair and transparent royalty sharing
- 🔒 **Staking System**: Stake STX tokens to participate in pools
- 📊 **Reward Calculation**: Proportional reward distribution based on stakes
- 🛡️ **Access Control**: Owner-only functions with proper authorization
- ⚡ **Real-time Tracking**: Monitor pool performance and earnings
- 🚨 **Emergency Controls**: Safety mechanisms for fund recovery

## 🚀 Quick Start

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing
- Stacks wallet for interactions

### Installation

```bash
git clone https://github.com/your-username/Blockchain-based-Mining-Royalties-Distribution
cd Blockchain-based-Mining-Royalties-Distribution
clarinet check
```

### Testing

```bash
npm install
npm test
```

## 📋 Contract Functions

### 🔧 Admin Functions

#### `create-mining-pool`
Creates a new mining pool (owner only).

```clarity
(create-mining-pool (name "Pool Name") (royalty-rate u500) (min-stake u1000000))
```

**Parameters:**
- `name`: Pool name (up to 50 characters)
- `royalty-rate`: Rate in basis points (500 = 5%)
- `min-stake`: Minimum stake amount in microSTX

#### `toggle-pool-status`
Activates or deactivates a pool.

```clarity
(toggle-pool-status u1)
```

#### `update-pool-settings`
Updates pool parameters.

```clarity
(update-pool-settings u1 u750 u2000000)
```

### 💎 User Functions

#### `stake-in-pool`
Stake STX tokens in a specific pool.

```clarity
(stake-in-pool u1 u5000000)
```

#### `claim-rewards`
Claim accumulated rewards from a pool.

```clarity
(claim-rewards u1)
```

#### `withdraw-stake`
Withdraw staked tokens (partial or full).

```clarity
(withdraw-stake u1 u1000000)
```

### 📈 Revenue Management

#### `add-revenue`
Add mining revenue to a pool (pool owner only).

```clarity
(add-revenue u1 u10000000)
```

### 📊 Read-Only Functions

#### Pool Information
- `get-mining-pool`: Get pool details
- `get-pool-total-stakes`: Total stakes in a pool
- `get-pool-participants`: List of pool participants

#### User Information
- `get-pool-stake`: User's stake in a specific pool
- `get-user-pools`: All pools a user participates in
- `calculate-rewards`: Calculate pending rewards

#### Contract State
- `get-contract-owner`: Contract owner address
- `get-pool-counter`: Total pools created
- `get-total-pools`: Active pools count

## 🏗️ Contract Architecture

### Data Structures

#### Mining Pools
```clarity
{
  name: (string-ascii 50),
  owner: principal,
  total-revenue: uint,
  total-distributed: uint,
  active: bool,
  created-at: uint,
  royalty-rate: uint,
  min-stake: uint
}
```

#### Pool Stakes
```clarity
{
  amount: uint,
  last-claim: uint,
  pending-rewards: uint
}
```

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| `u100` | `ERR_UNAUTHORIZED` | Unauthorized access attempt |
| `u101` | `ERR_POOL_NOT_FOUND` | Pool does not exist |
| `u102` | `ERR_INSUFFICIENT_BALANCE` | Insufficient balance for operation |
| `u103` | `ERR_INVALID_AMOUNT` | Invalid amount specified |
| `u104` | `ERR_POOL_EXISTS` | Pool already exists |
| `u105` | `ERR_NO_STAKE` | No stake found for user |
| `u106` | `ERR_POOL_INACTIVE` | Pool is not active |
| `u107` | `ERR_INVALID_SHARE` | Invalid royalty rate |
| `u108` | `ERR_DISTRIBUTION_FAILED` | Distribution operation failed |

## 💡 Usage Examples

### Creating a Pool

```clarity
;; Create a mining pool with 5% royalty rate and 1 STX minimum stake
(contract-call? .mining-royalties create-mining-pool 
  "Bitcoin Mining Pool" 
  u500 
  u1000000)
```

### Participating in a Pool

```clarity
;; Stake 5 STX in pool #1
(contract-call? .mining-royalties stake-in-pool u1 u5000000)

;; Check rewards
(contract-call? .mining-royalties calculate-rewards u1 tx-sender)

;; Claim rewards
(contract-call? .mining-royalties claim-rewards u1)
```

### Managing Revenue

```clarity
;; Pool owner adds 10 STX revenue
(contract-call? .mining-royalties add-revenue u1 u10000000)
```

## 🔒 Security Features

- ✅ **Access Control**: Owner-only administrative functions
- ✅ **Input Validation**: Comprehensive parameter checking
- ✅ **Safe Math**: Overflow protection in calculations
- ✅ **Emergency Controls**: Contract owner can recover funds
- ✅ **State Consistency**: Atomic operations maintain data integrity

## 🧪 Testing

The contract includes comprehensive tests covering:

- Pool creation and management
- Staking and withdrawal operations
- Revenue addition and distribution
- Reward calculation accuracy
- Error handling scenarios
- Access control verification

Run tests with:
```bash
npm test
```

## 📈 Economics

### Reward Distribution

Rewards are distributed proportionally based on stake size:

```
User Reward = (User Stake / Total Pool Stakes) × Pool Revenue
```

### Fees

- No platform fees (configurable by pool owners)
- Pool owners set their own royalty rates
- All fees are transparent and on-chain

## 🛣️ Roadmap

- [ ] 🎯 Multi-token support (SIP-010 tokens)
- [ ] 📊 Enhanced analytics and reporting
- [ ] 🔄 Automatic compound staking
- [ ] 🤝 Pool delegation mechanisms
- [ ] 📱 Frontend integration
- [ ] 🔗 Cross-chain bridge support



## 📄 License

This project is licensed under the MIT License


---

Built with ❤️ for the Stacks ecosystem



