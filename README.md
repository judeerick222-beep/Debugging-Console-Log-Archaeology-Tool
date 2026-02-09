# Debugging Console Log Archaeology Tool

A Clarity smart contract system designed to track and analyze debugging patterns in code repositories, helping developers identify poor debugging practices and promote better development habits.

## 🎯 Overview

The Debugging Console Log Archaeology Tool is a blockchain-based solution that monitors and records debugging practices across development teams. It identifies forgotten debug statements (like `console.log('HERE')`, `console.log('WTF')`, etc.) and provides metrics on debugging quality.

This system consists of two main smart contracts that work together to create a comprehensive debugging archaeology platform:

1. **Proper Debugging Tool Avoidance Score Contract** - Tracks how often developers use console.logs instead of proper debugging tools
2. **Committed Debug Code to Production Shame Bell Contract** - Alerts and records instances where debug code makes it to production

## 🔑 Key Features

### Debugging Pattern Tracking
- Records instances of console.log usage across codebases
- Categorizes debug statements by severity and type
- Maintains historical records of debugging practices

### Developer Scoring System
- Calculates avoidance scores for proper debugging tools
- Tracks improvement over time
- Provides comparative metrics across teams

### Production Incident Alerts
- Monitors production deployments for debug code
- Triggers alerts when debug statements are detected
- Maintains a "shame bell" record for visibility

### Analytics & Reporting
- Generate reports on debugging practices
- Track patterns across multiple repositories
- Identify teams needing debugging tool training

## 📋 Smart Contracts

### 1. Proper Debugging Tool Avoidance Score
This contract tracks and scores developers based on their debugging tool usage patterns.

**Key Functions:**
- `record-console-log`: Records a console.log incident
- `get-avoidance-score`: Retrieves the avoidance score for a developer
- `get-total-incidents`: Gets total console.log count for a user
- `update-score`: Recalculates and updates debugging scores

### 2. Committed Debug Code to Production Shame Bell
This contract manages the alerting system for debug code that reaches production.

**Key Functions:**
- `ring-shame-bell`: Triggers an alert for production debug code
- `get-bell-rings`: Retrieves the number of times the bell has rung for a user
- `get-incident-details`: Fetches details about specific production incidents
- `acknowledge-incident`: Allows developers to acknowledge and learn from incidents

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

1. Clone the repository:
```bash
git clone https://github.com/judeerick222-beep/Debugging-Console-Log-Archaeology-Tool.git
cd Debugging-Console-Log-Archaeology-Tool
```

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
clarinet test
```

## 🔧 Development

### Project Structure
```
Debugging-Console-Log-Archaeology-Tool/
├── contracts/
│   ├── proper-debugging-tool-avoidance-score.clar
│   └── committed-debug-code-to-prod-shame-bell.clar
├── tests/
│   ├── proper-debugging-tool-avoidance-score.test.ts
│   └── committed-debug-code-to-prod-shame-bell.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Running Tests
```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/proper-debugging-tool-avoidance-score.test.ts
```

### Deployment

Deploy to devnet:
```bash
clarinet integrate
```

Deploy to testnet/mainnet:
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

## 📊 Usage Examples

### Recording a Console Log Incident
```clarity
(contract-call? .proper-debugging-tool-avoidance-score 
  record-console-log 
  tx-sender 
  "console.log('HERE')" 
  "authentication.clar")
```

### Checking Avoidance Score
```clarity
(contract-call? .proper-debugging-tool-avoidance-score 
  get-avoidance-score 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Ringing the Shame Bell
```clarity
(contract-call? .committed-debug-code-to-prod-shame-bell 
  ring-shame-bell 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
  "console.log(response)" 
  "api-handler.clar")
```

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 License

This project is open source and available under the MIT License.

## 🙏 Acknowledgments

- Built with [Clarinet](https://github.com/hirosystems/clarinet)
- Powered by [Stacks Blockchain](https://www.stacks.co/)
- Inspired by real-world debugging archaeology experiences

## 📧 Contact

Project maintained by: judeerick222-beep

GitHub: [@judeerick222-beep](https://github.com/judeerick222-beep)

---

**Remember:** Use proper debugging tools, not console.logs! 🔍
