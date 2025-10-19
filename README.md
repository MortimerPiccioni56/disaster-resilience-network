# Disaster Resilience Network

A community disaster preparedness and response platform that coordinates resources, communication, and mutual aid during emergencies. Built on Stacks blockchain using Clarity smart contracts for transparency and decentralized governance.

## Overview

The Disaster Resilience Network is designed to help communities prepare for, respond to, and recover from disasters through coordinated resource management and response coordination. The platform features early warning systems, resource stockpiling management, and community-driven emergency response capabilities.

## Key Features

### Emergency Resources Management
- **Resource Inventory**: Track community emergency resources including food, water, medical supplies, and temporary shelter capacity
- **Expiration Tracking**: Monitor resource expiration dates and coordinate restocking efforts
- **Rapid Deployment**: Enable quick resource deployment during emergencies
- **Community Contributions**: Allow community members to contribute resources to the shared pool

### Response Coordination
- **Volunteer Dispatch**: Coordinate volunteer deployment for disaster response activities
- **Resource Distribution**: Manage efficient distribution of emergency resources
- **Communication Relay**: Maintain emergency contact networks and communication channels
- **Recovery Tracking**: Monitor community recovery progress post-disaster

## Smart Contracts

### 1. Emergency Resources Contract
Manages the community emergency resource inventory system:
- Resource registration and tracking
- Expiration date monitoring
- Distribution management
- Community contribution tracking
- Resource availability reporting

### 2. Response Coordination Contract
Handles disaster response coordination:
- Volunteer registration and deployment
- Emergency contact network management
- Response activity coordination
- Recovery progress tracking
- Communication relay systems

## Architecture

The platform utilizes two main Clarity smart contracts deployed on the Stacks blockchain:

```
disaster-resilience-network/
├── contracts/
│   ├── emergency-resources.clar     # Resource management contract
│   └── response-coordination.clar   # Response coordination contract
├── tests/                          # Contract tests
├── settings/                       # Network configurations
└── Clarinet.toml                  # Project configuration
```

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) - For running tests
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contracts

### Installation

1. Clone the repository:
```bash
git clone https://github.com/MortimerPiccioni56/disaster-resilience-network.git
cd disaster-resilience-network
```

2. Install dependencies:
```bash
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

## Usage

### Resource Management
- Register emergency resources with the community inventory
- Set expiration dates and quantities
- Track resource usage and availability
- Coordinate restocking efforts

### Response Coordination
- Register as a volunteer responder
- Coordinate emergency response activities
- Maintain contact networks
- Track recovery progress

## Development

### Running Tests
```bash
clarinet test
```

### Contract Deployment
```bash
clarinet deploy --testnet
```

### Local Development
```bash
clarinet integrate
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Community

- **Discord**: Join our community discussions
- **GitHub Issues**: Report bugs and request features
- **Documentation**: Comprehensive guides and API references

## Emergency Contact

In case of actual emergencies, always contact your local emergency services first. This platform is designed to supplement, not replace, official emergency response systems.

---

*Building resilient communities through decentralized disaster preparedness and response coordination.*