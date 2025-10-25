# 💰 Transparent Public Pension System

🏛️ A decentralized, transparent pension system built on the Stacks blockchain using Clarity smart contracts.

## 🌟 Overview

This smart contract implements a fully transparent public pension system where:
- 👥 Citizens can register and make contributions
- 📊 All transactions and balances are publicly verifiable
- 🔒 Funds are securely managed on the blockchain
- 💵 Retirement benefits are calculated based on contributions and vesting periods
- 📈 Annual fund data is recorded for complete transparency

## ✨ Key Features

- **🆔 Participant Registration**: Citizens can register with their age
- **💳 Contribution System**: Make pension contributions with minimum amounts
- **📅 Vesting Schedule**: 10-year full vesting with graduated benefits
- **🏖️ Retirement Process**: Automated eligibility checks and benefit calculations
- **💰 Monthly Pension Claims**: Retired participants can claim monthly benefits
- **📊 Transparency**: All fund statistics and contribution history are public
- **🔧 Administrative Controls**: Owner-only functions for system management

## 🏗️ Contract Architecture

### 📋 Constants
- **Minimum Contribution**: 1,000,000 microSTX (1 STX)
- **Vesting Period**: 10 years for full benefits
- **Retirement Age**: 65 years
- **Blocks Per Year**: 52,560 (approximately)

### 🗂️ Data Structures

#### Participants Map
Stores individual participant information:
- Total contributions
- Years of contributions
- First contribution block
- Retirement status
- Age and activity status

#### Contribution History
Tracks yearly contributions per participant for transparency.

#### Retirement Benefits
Stores calculated pension amounts for retired participants.

## 🚀 Usage Instructions

### 👤 For Participants

#### 1. Register as a Participant
```clarity
(contract-call? .transparent-public-pension-system register-participant u30)
```
*Replace u30 with your actual age*

#### 2. Make a Contribution
```clarity
(contract-call? .transparent-public-pension-system make-contribution u5000000)
```
*Contribute 5 STX (5,000,000 microSTX)*

#### 3. Check Your Information
```clarity
(contract-call? .transparent-public-pension-system get-participant-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### 4. Retire (when eligible)
```clarity
(contract-call? .transparent-public-pension-system retire)
```
*Must be 65+ years old with 5+ contribution years*

#### 5. Claim Monthly Pension
```clarity
(contract-call? .transparent-public-pension-system claim-monthly-pension)
```

### 📊 For Transparency

#### Check Fund Statistics
```clarity
(contract-call? .transparent-public-pension-system get-fund-stats)
```

#### View Contribution History
```clarity
(contract-call? .transparent-public-pension-system get-contribution-history 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u2024)
```

#### Calculate Pension Amount
```clarity
(contract-call? .transparent-public-pension-system calculate-pension-amount 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## 🧮 Benefit Calculation

Pension benefits are calculated using:
```
Pension = (Total Contributions × Benefit Rate × Vesting Percentage) / 10,000
```

### 🎯 Vesting Schedule
- **Years 1-9**: 10% per year (10%, 20%, 30%, etc.)
- **Year 10+**: 100% vesting

### 💯 Example Calculation
If someone contributes 100 STX over 10 years:
- **Vesting**: 100% (10 years)
- **Benefit Rate**: 50% (default)
- **Pension**: (100 × 50 × 100) / 10,000 = 50 STX total
- **Monthly**: 50 STX / 12 = ~4.17 STX per month

## 🔐 Administrative Functions

### Update Benefit Rate
```clarity
(contract-call? .transparent-public-pension-system update-benefit-rate u60)
```

### Emergency Withdrawal
```clarity
(contract-call? .transparent-public-pension-system emergency-withdrawal u1000000)
```

### Record Annual Data
```clarity
(contract-call? .transparent-public-pension-system record-annual-data u2024 u50000000 u10000000 u100)
```

## 🛡️ Security Features

- ✅ **Access Control**: Owner-only administrative functions
- ✅ **Input Validation**: All parameters are validated
- ✅ **Fund Protection**: Secure STX transfer mechanisms
- ✅ **State Consistency**: Atomic operations prevent inconsistent states
- ✅ **Eligibility Checks**: Automated retirement eligibility verification

## 🔍 Error Codes

| Code | Description |
|------|-------------|
| u100 | Owner only function |
| u101 | Participant not found |
| u102 | Participant already exists |
| u103 | Insufficient funds |
| u104 | Not eligible for operation |
| u105 | Invalid amount |
| u106 | Vesting period issue |
| u107 | Already retired |
| u108 | Not retired |

## 🚦 Development Setup

1. **Install Clarinet**
   ```bash
   curl -L https://github.com/hirosystems/clarinet/releases/latest/download/clarinet-linux-x64-glibc.tar.gz | tar xz
   ```

2. **Check Contract**
   ```bash
   clarinet check
   ```

3. **Run Tests**
   ```bash
   clarinet test
   ```

4. **Deploy Locally**
   ```bash
   clarinet integrate
   ```

## 📈 Transparency Benefits

- 🔍 **Public Verification**: All transactions visible on blockchain
- 📊 **Real-time Monitoring**: Live fund balance and statistics
- 🏛️ **Democratic Oversight**: Community can verify fund management
- 📋 **Audit Trail**: Complete history of all contributions and payouts
- 🎯 **Predictable Benefits**: Clear calculation rules for all participants


## 📜 License

This project is open source and available under the MIT License.




