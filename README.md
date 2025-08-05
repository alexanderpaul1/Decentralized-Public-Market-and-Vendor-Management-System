# Decentralized Public Market and Vendor Management System

A comprehensive blockchain-based system for managing public markets, vendors, and community commerce using Stacks blockchain and Clarity smart contracts.

## System Overview

This system consists of five interconnected smart contracts that manage all aspects of public market operations:

### 1. Vendor Permits Contract
- Issues and tracks permits for farmers markets and street vendors
- Manages permit applications, approvals, and renewals
- Tracks permit status and expiration dates
- Handles permit fees and compliance requirements

### 2. Market Space Allocation Contract
- Assigns vendor stalls and manages market layout optimization
- Tracks space availability and reservations
- Manages space pricing and allocation algorithms
- Handles space transfers and cancellations

### 3. Food Safety Compliance Contract
- Monitors vendor compliance with health department regulations
- Tracks inspection scores and compliance history
- Manages certification requirements and renewals
- Issues compliance alerts and violations

### 4. Payment Processing Contract
- Facilitates transactions between vendors and customers
- Manages escrow services for market transactions
- Handles payment disputes and refunds
- Tracks transaction history and analytics

### 5. Market Promotion Coordination Contract
- Coordinates advertising and community outreach for public markets
- Manages promotional campaigns and events
- Tracks marketing budgets and ROI
- Facilitates vendor participation in promotions

## Key Features

- **Decentralized Governance**: Community-driven decision making
- **Transparent Operations**: All transactions and decisions recorded on blockchain
- **Automated Compliance**: Smart contract enforcement of regulations
- **Efficient Resource Allocation**: Optimized space and resource management
- **Secure Payments**: Blockchain-based payment processing
- **Community Engagement**: Integrated promotion and outreach tools

## Technical Architecture

- **Blockchain**: Stacks blockchain
- **Smart Contracts**: Clarity programming language
- **Testing**: Vitest framework
- **Configuration**: Clarinet development environment

## Getting Started

1. Install Clarinet CLI
2. Clone this repository
3. Run \`clarinet check\` to validate contracts
4. Run \`npm test\` to execute test suite
5. Deploy to testnet using \`clarinet deploy\`

## Contract Interactions

Each contract operates independently while maintaining data consistency across the system. Vendors interact with multiple contracts throughout their market participation lifecycle.

## Security Considerations

- All contracts implement proper access controls
- Input validation prevents malicious data entry
- Emergency pause mechanisms for critical situations
- Regular security audits recommended

## Community Governance

The system supports community governance through:
- Voting mechanisms for policy changes
- Transparent fee structures
- Community-driven market rules
- Vendor representation in decision making
