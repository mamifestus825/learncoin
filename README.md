# 🎓 Learncoin - Learning Reward Tokens

A decentralized learning reward system built on the Stacks blockchain that incentivizes educational progress through token rewards.

## 🌟 Overview

Learncoin is a smart contract system that enables educational platforms to reward students with crypto tokens for completing learning modules and achieving educational milestones. The system tracks progress, issues rewards, and maintains a transparent record of learning achievements on the blockchain.

## 🔧 Core Features

### 📚 Learning Modules Management
- Create and manage educational modules with customizable reward structures
- Set completion requirements and reward amounts per module
- Track module difficulty levels and prerequisites

### 🏆 Token Rewards System  
- Earn Learncoin tokens by completing learning modules
- Automatic reward distribution upon module completion
- Progressive reward scaling based on module difficulty

### 📊 Progress Tracking
- Immutable record of learning achievements
- Student progress analytics and statistics
- Completion timestamps and verification

### 👨‍🏫 Instructor Controls
- Module creation and management capabilities
- Reward pool funding and distribution control
- Student progress monitoring tools

## 🏗️ Smart Contract Architecture

The system consists of two main smart contracts:

1. **`learncoin.clar`** - Core token contract handling:
   - Token minting and distribution
   - Balance management
   - Reward pool operations

2. **`learning-modules.clar`** - Module management contract handling:
   - Learning module creation and management
   - Progress tracking and completion verification
   - Integration with token rewards

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation

1. Clone this repository
2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## 🎯 Use Cases

- **Educational Platforms**: Integrate token rewards into existing learning systems
- **Corporate Training**: Incentivize employee skill development
- **Bootcamps & Courses**: Reward student progress and completion
- **Self-Learning**: Personal achievement tracking with crypto incentives

## 🔒 Security Features

- Access control for administrative functions
- Input validation and error handling
- Safe arithmetic operations to prevent overflow
- Module completion verification to prevent gaming

## 📈 Token Economics

- Tokens are minted as rewards for legitimate learning achievements
- Instructors fund reward pools for their modules
- Students earn tokens proportional to module difficulty and completion quality
- Transparent on-chain record of all token distributions

## 🤝 Contributing

This project is part of a blockchain learning initiative. The contracts are designed to be simple, secure, and educational.

## 📄 License

Educational use - Built for learning and demonstration purposes.

---

*Learncoin - Making education rewarding on the blockchain* 🚀
