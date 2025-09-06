# Disaster Response Coordination System

A blockchain-based disaster response coordination system built with Clarity smart contracts on the Stacks blockchain. This system enables efficient emergency resource allocation and multi-agency communication during disaster response operations.

## Overview

The Disaster Response Coordination System provides a transparent, immutable, and decentralized platform for coordinating disaster response efforts. It consists of two main smart contracts that work together to manage emergency resources and facilitate communication between multiple response agencies.

### Key Features

- **Emergency Resource Allocation**: Automated and transparent resource deployment based on priority and availability
- **Multi-Agency Communication**: Secure communication channels between different emergency response agencies
- **Resource Tracking**: Real-time monitoring of resource availability, deployment, and usage
- **Priority-Based Response**: Intelligent resource allocation based on emergency severity and geographic location
- **Immutable Records**: Transparent and auditable disaster response operations
- **Decentralized Coordination**: No single point of failure in the coordination system

## System Architecture

### Smart Contracts

1. **Resource Allocation Contract** (`resource-allocation.clar`)
   - Manages emergency resources (personnel, equipment, supplies)
   - Handles resource deployment requests
   - Tracks resource availability and status
   - Implements priority-based allocation algorithms

2. **Multi-Agency Communication Contract** (`multi-agency-communication.clar`)
   - Facilitates secure communication between agencies
   - Manages emergency alerts and notifications
   - Coordinates response efforts across organizations
   - Maintains communication logs and audit trails

### Core Components

#### Resource Management
- Resource registration and inventory tracking
- Automatic resource allocation based on emergency parameters
- Resource status monitoring (available, deployed, maintenance)
- Geographic-based resource deployment

#### Emergency Response Workflow
1. Emergency incident reporting
2. Automatic resource assessment and allocation
3. Multi-agency notification and coordination
4. Real-time resource deployment tracking
5. Post-incident reporting and analysis

#### Communication System
- Emergency alert broadcasting
- Inter-agency message routing
- Priority-based communication queues
- Secure message encryption and verification

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

### Data Structures

#### Resource Types
- Personnel (first responders, medical staff, specialists)
- Equipment (vehicles, medical equipment, communication devices)
- Supplies (medical supplies, food, water, shelter materials)

#### Emergency Classifications
- **Level 1**: Minor incidents (local response)
- **Level 2**: Moderate incidents (regional coordination)
- **Level 3**: Major incidents (state/national response)
- **Level 4**: Catastrophic incidents (international assistance)

#### Agency Types
- Fire Department
- Police Department
- Emergency Medical Services
- National Guard
- Red Cross
- FEMA
- Local Emergency Management

## Installation and Setup

### Prerequisites
- Clarinet CLI installed
- Node.js (v16 or higher)
- Git

### Getting Started

1. Clone the repository:
```bash
git clone https://github.com/oladipodara27/disaster-response-system.git
cd disaster-response-system
```

2. Install dependencies:
```bash
npm install
```

3. Run contract checks:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Development Workflow

1. **Contract Development**: All smart contracts are located in the `contracts/` directory
2. **Testing**: Test files are in the `tests/` directory
3. **Configuration**: Network configurations are in the `settings/` directory

## Contract Functions

### Resource Allocation Contract

#### Public Functions
- `register-resource`: Register new resources in the system
- `request-resource-allocation`: Request resources for an emergency
- `deploy-resource`: Deploy allocated resources to incident location
- `update-resource-status`: Update the status of deployed resources
- `release-resource`: Return resources to available pool

#### Read-Only Functions
- `get-resource-info`: Retrieve information about specific resources
- `get-available-resources`: List all available resources by type
- `get-emergency-status`: Get current status of an emergency incident
- `calculate-resource-priority`: Calculate resource allocation priority

### Multi-Agency Communication Contract

#### Public Functions
- `register-agency`: Register a response agency in the system
- `send-emergency-alert`: Broadcast emergency alerts to relevant agencies
- `send-agency-message`: Send direct messages between agencies
- `update-response-status`: Update agency response status
- `coordinate-joint-response`: Coordinate multi-agency response efforts

#### Read-Only Functions
- `get-agency-info`: Retrieve agency registration information
- `get-emergency-alerts`: List active emergency alerts
- `get-communication-log`: Retrieve communication history
- `get-response-coordination`: Get current coordination status

## Usage Examples

### Registering an Emergency Resource
```clarity
(register-resource 
  "ambulance-001" 
  "vehicle" 
  { location: "downtown-station", capacity: u4, status: "available" })
```

### Requesting Resource Allocation
```clarity
(request-resource-allocation 
  "incident-12345" 
  { type: "medical-emergency", priority: u3, location: "main-street" }
  (list "ambulance" "paramedics"))
```

### Sending Emergency Alert
```clarity
(send-emergency-alert 
  "Structure fire at 123 Main St - immediate response required" 
  u3 
  (list "fire-dept" "police" "ems"))
```

## Security Features

- **Access Control**: Role-based permissions for different user types
- **Data Integrity**: Cryptographic verification of all transactions
- **Transparency**: All operations recorded on immutable blockchain
- **Decentralization**: No central authority controls the system
- **Audit Trail**: Complete history of all emergency response activities

## Testing

The system includes comprehensive test suites covering:

- Resource allocation algorithms
- Communication protocols
- Emergency response workflows
- Security and access control
- Edge cases and error handling

Run all tests with:
```bash
clarinet test
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Deployment

### Testnet Deployment
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Contact

For questions, support, or contributions, please contact the development team or open an issue on GitHub.

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Hiro Systems for Clarinet development tools
- Emergency response professionals who provided domain expertise
- Open source community for continuous improvements

---

**Note**: This system is designed for emergency coordination purposes. Always follow local emergency protocols and regulations when implementing disaster response procedures.
