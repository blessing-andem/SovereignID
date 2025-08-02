# SovereignID

## Self-Sovereign Identity Infrastructure on Stacks Blockchain

[![License: ISC](https://img.shields.io/badge/License-ISC-blue.svg)](https://opensource.org/licenses/ISC)
[![Clarity Version](https://img.shields.io/badge/Clarity-3.0-brightgreen.svg)](https://docs.stacks.co/clarity)
[![Tests](https://img.shields.io/badge/Tests-Vitest-yellow.svg)](https://vitest.dev/)

## Overview

SovereignID is a comprehensive blockchain-based identity management system that puts users in complete control of their digital identity, credentials, and reputation. Built on the Stacks blockchain, it provides a trustless, decentralized platform where individuals can create verifiable digital identities, manage credentials from multiple issuers, maintain reputation scores, and leverage zero-knowledge proofs for privacy-preserving verification.

## Key Features

### 🔐 Self-Sovereign Identity Management

- **Decentralized Identity Creation**: Users create and control their own digital identities
- **Recovery Mechanisms**: Optional recovery addresses for identity restoration
- **Identity Status Tracking**: Real-time status monitoring (ACTIVE, RECOVERED)

### 🏆 Verifiable Credentials System

- **Multi-Issuer Support**: Accept credentials from any registered identity
- **Tamper-Proof Storage**: Cryptographically secure credential storage
- **Expiration Management**: Time-based credential validity
- **Revocation Support**: Issuers can revoke credentials when necessary

### 🕵️ Zero-Knowledge Proof Integration

- **Privacy-Preserving Verification**: Prove identity attributes without revealing data
- **Administrative Verification**: Secure proof validation process
- **Cryptographic Integrity**: Robust proof data validation

### ⭐ Reputation Scoring

- **Dynamic Reputation**: Administrative reputation score management
- **Score Bounds**: Configurable minimum and maximum reputation scores
- **Historical Tracking**: Reputation changes tracked over time

### 🛡️ Security Features

- **Input Validation**: Comprehensive validation for all user inputs
- **Access Control**: Role-based permissions for sensitive operations
- **Error Handling**: Detailed error codes for debugging and user feedback

## Architecture

### Smart Contract Structure

```
sovereign-id.clar
├── Error Codes & Constants
├── Data Structures
│   ├── identities (Core Identity Registry)
│   ├── credentials (Verifiable Credentials Store)
│   └── zero-knowledge-proofs (ZK Proof Repository)
├── Input Validation Functions
├── Administrative Functions
├── Identity Management Core
├── Zero-Knowledge Proof System
├── Verifiable Credentials Management
├── Reputation Scoring System
├── Identity Recovery Mechanisms
└── Read-Only Query Functions
```

### Data Models

#### Identity Structure

```clarity
{
  hash: (buff 32),                    ; Identity hash
  credentials: (list 10 principal),   ; Associated credentials
  reputation-score: uint,             ; Current reputation score
  recovery-address: (optional principal), ; Recovery mechanism
  last-updated: uint,                 ; Last modification block
  status: (string-ascii 20)          ; Current status
}
```

#### Credential Structure

```clarity
{
  subject: principal,                 ; Credential holder
  claim-hash: (buff 32),             ; Cryptographic claim hash
  expiration: uint,                  ; Expiration block height
  revoked: bool,                     ; Revocation status
  metadata: (string-utf8 256)       ; Additional metadata
}
```

#### Zero-Knowledge Proof Structure

```clarity
{
  prover: principal,                 ; Proof submitter
  verified: bool,                    ; Verification status
  timestamp: uint,                   ; Submission timestamp
  proof-data: (buff 1024)          ; Cryptographic proof data
}
```

## Installation & Setup

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0+
- [Node.js](https://nodejs.org/) v18+
- [Stacks CLI](https://docs.stacks.co/stacks-cli) (optional)

### Quick Start

1. **Clone the repository**

   ```bash
   git clone https://github.com/blessing-andem/SovereignID.git
   cd SovereignID
   ```

2. **Install dependencies**

   ```bash
   npm install
   ```

3. **Check contract syntax**

   ```bash
   clarinet check
   ```

4. **Run tests**

   ```bash
   npm test
   ```

## Usage

### Basic Identity Operations

#### 1. Register New Identity

```clarity
(contract-call? .sovereign-id register-identity 
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  (some 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
)
```

#### 2. Issue Credential

```clarity
(contract-call? .sovereign-id issue-credential
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ; subject
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890  ; claim-hash
  u1000  ; expiration block
  u"Educational Certificate"  ; metadata
)
```

#### 3. Submit Zero-Knowledge Proof

```clarity
(contract-call? .sovereign-id submit-proof
  0x9876543210fedcba9876543210fedcba9876543210fedcba9876543210fedcba
  0x1234567890abcdef...  ; proof-data (1024 bytes)
)
```

### Query Functions

#### Get Identity Information

```clarity
(contract-call? .sovereign-id get-identity 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Verify Credential

```clarity
(contract-call? .sovereign-id verify-credential
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ; issuer
  u0  ; nonce
)
```

## Testing

The project includes comprehensive test coverage using Vitest and Clarinet SDK.

### Run All Tests

```bash
npm test
```

### Run Tests with Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

### Test Categories

- **Identity Management Tests**: Registration, recovery, and status management
- **Credential Tests**: Issuance, verification, and revocation
- **Zero-Knowledge Proof Tests**: Submission and verification
- **Reputation System Tests**: Score updates and validation
- **Access Control Tests**: Authorization and permission validation
- **Error Handling Tests**: Invalid input and edge case handling

## API Reference

### Public Functions

| Function | Description | Access Level |
|----------|-------------|--------------|
| `register-identity` | Create new self-sovereign identity | Public |
| `submit-proof` | Submit zero-knowledge proof | Registered users |
| `verify-proof` | Verify submitted proof | Admin only |
| `issue-credential` | Issue verifiable credential | Registered users |
| `revoke-credential` | Revoke issued credential | Issuer only |
| `update-reputation` | Update reputation score | Admin only |
| `initiate-recovery` | Recover identity via recovery address | Recovery address |
| `set-admin` | Transfer admin privileges | Admin only |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-identity` | Retrieve identity profile | Identity data or none |
| `get-credential` | Get credential by issuer/nonce | Credential data or none |
| `verify-credential` | Check credential validity | Boolean result |
| `get-proof` | Retrieve zero-knowledge proof | Proof data or none |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 1000 | `ERR-NOT-AUTHORIZED` | Insufficient permissions |
| 1001 | `ERR-ALREADY-REGISTERED` | Identity already exists |
| 1002 | `ERR-NOT-REGISTERED` | Identity not found |
| 1003 | `ERR-INVALID-PROOF` | Invalid proof submission |
| 1004 | `ERR-INVALID-CREDENTIAL` | Invalid credential data |
| 1005 | `ERR-EXPIRED-CREDENTIAL` | Credential has expired |
| 1006 | `ERR-REVOKED-CREDENTIAL` | Credential has been revoked |
| 1007 | `ERR-INVALID-SCORE` | Invalid reputation score |
| 1008 | `ERR-INVALID-INPUT` | Invalid input parameters |
| 1009 | `ERR-INVALID-EXPIRATION` | Invalid expiration time |
| 1010 | `ERR-INVALID-RECOVERY-ADDRESS` | Invalid recovery address |
| 1011 | `ERR-INVALID-PROOF-DATA` | Invalid proof data format |

## Security Considerations

### Input Validation

- All user inputs are validated against predefined constraints
- Hash values must be non-zero and properly formatted
- Metadata length is limited to prevent abuse
- Expiration times must be in the future

### Access Control

- Administrative functions restricted to admin principal
- Credential revocation limited to original issuer
- Identity recovery requires designated recovery address
- Zero-knowledge proof verification is admin-controlled

### Data Integrity

- Cryptographic hashes ensure data tamper-evidence
- Immutable credential storage on blockchain
- Time-based expiration prevents stale credentials
- Revocation mechanism for compromised credentials

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines

- Follow Clarity best practices and conventions
- Write comprehensive tests for new features
- Update documentation for API changes
- Ensure all tests pass before submitting PRs

## Roadmap

### Phase 1: Core Infrastructure ✅

- [x] Basic identity registration
- [x] Credential issuance and verification
- [x] Zero-knowledge proof system
- [x] Reputation scoring
- [x] Recovery mechanisms

### Phase 2: Advanced Features (In Progress)

- [ ] Multi-signature identity management
- [ ] Batch credential operations
- [ ] Advanced zero-knowledge proof types
- [ ] Reputation decay mechanisms
- [ ] Cross-chain compatibility

### Phase 3: Ecosystem Integration (Planned)

- [ ] Web3 wallet integration
- [ ] DID specification compliance
- [ ] Interoperability with other identity systems
- [ ] Mobile SDK development
- [ ] Enterprise integration tools

## License

This project is licensed under the ISC License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built on the [Stacks blockchain](https://www.stacks.co/)
- Powered by [Clarity smart contracts](https://docs.stacks.co/clarity)
- Testing framework by [Clarinet](https://github.com/hirosystems/clarinet)

---

**SovereignID** - Empowering true digital sovereignty through decentralized identity management.
