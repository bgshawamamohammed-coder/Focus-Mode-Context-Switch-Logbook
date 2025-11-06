# Focus-Mode-Context-Switch-Logbook

A Clarity smart contract system that chronicles the micro-switches that turn deep work into shallow paddling. This project tracks attention fragmentation patterns and provides insights into productivity disruptions.

## Overview

Focus-Mode-Context-Switch-Logbook is a decentralized application built on the Stacks blockchain that measures and records context switches in your workflow. It consists of two core smart contracts designed to help users understand and optimize their focus patterns.

**Description:** Chronicles the micro-switches that turn deep work into shallow paddling.

## Features

### Notification Fractal Fragmentation
Measures the attention cost of every ping, ding, and zing. This contract tracks notification-induced interruptions and quantifies their cumulative impact on productivity.

### Tab-Hop Latency Mapper
Visualizes average time between 'just checking' and 'where was I?' This contract monitors browser tab switching patterns and calculates the latency cost of context switching.

## Architecture

The system consists of two independent smart contracts:

1. **notification-fractal-fragmentation.clar** - Handles notification tracking and attention cost calculation
2. **tab-hop-latency-mapper.clar** - Manages tab switching metrics and latency mapping

Both contracts operate independently without cross-contract calls or trait dependencies, ensuring maximum simplicity and reliability.

## Technology Stack

- **Language:** Clarity
- **Blockchain:** Stacks
- **Development Framework:** Clarinet
- **Testing:** Vitest with Clarity integration

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
git clone <repository-url>
cd Focus-Mode-Context-Switch-Logbook
npm install
```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
npm test
```

### Project Structure

```
Focus-Mode-Context-Switch-Logbook/
├── contracts/
│   ├── notification-fractal-fragmentation.clar
│   └── tab-hop-latency-mapper.clar
├── tests/
│   ├── notification-fractal-fragmentation.test.ts
│   └── tab-hop-latency-mapper.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Smart Contract Details

### Notification Fractal Fragmentation

Tracks interruption events and maintains a ledger of attention costs. Each notification is logged with:
- Timestamp
- Interruption type
- Recovery time
- Cumulative cost

### Tab-Hop Latency Mapper

Maps context switching patterns with:
- Tab switch timestamps
- Return-to-task latency
- Pattern recognition
- Average distraction duration

## Use Cases

- **Personal Productivity Tracking:** Monitor your own focus patterns and identify improvement opportunities
- **Team Analytics:** Aggregate anonymized data to understand team-wide productivity blockers
- **Research:** Study the quantifiable impact of digital distractions on knowledge work
- **Workflow Optimization:** Data-driven insights for improving work environments

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT

## Contact

For questions or support, please open an issue in the repository.

---

*Built with Clarity on Stacks - where focus becomes an immutable record.*
