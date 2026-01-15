# Peer-to-Peer Bandwidth Trading Platform Contract

A decentralized marketplace smart contract enabling direct bandwidth exchange between network capacity providers and consumers, built on the Stacks blockchain using Clarity.

## Overview

This smart contract facilitates a trustless peer-to-peer bandwidth trading ecosystem where providers can offer their excess network capacity and consumers can purchase bandwidth on-demand. The platform features automated payments, quality assurance mechanisms, reputation management, and comprehensive performance analytics.

## Core Features

### Provider Management
- Register as a bandwidth provider with custom capacity, pricing, and location
- Update provider settings including price per megabyte, total capacity, and availability status
- Withdraw accumulated earnings directly to wallet
- Track performance metrics and reputation scores

### Consumer Management
- Register as a consumer with initial deposit
- Add funds to account balance for bandwidth purchases
- Start bandwidth sessions with qualified providers
- Rate completed sessions to maintain provider quality

### Session Management
- Create bandwidth sessions between consumers and providers
- Track bandwidth allocation and actual usage
- Automated payment processing with platform fee deduction
- Session lifecycle management from start to completion

### Reputation System
- Initial reputation score of 75 for all new users
- Dynamic reputation updates based on quality ratings
- Minimum reputation threshold of 50 required for transactions
- Weighted average calculation giving 90% weight to previous reputation and 10% to latest rating

### Platform Administration
- Enable or disable marketplace operations
- Withdraw accumulated platform fees
- Monitor platform-wide statistics

## Technical Specifications

### Platform Economics
- Platform commission: 2.5% (250 basis points)
- Rating scale: 1 to 100
- Reputation scale: 0 to 100
- Minimum reputation required: 50

### Validation Limits
- Maximum session ID: 1,000,000,000
- Location string length: 1 to 50 characters
- Analytics tracking period: 1,000 blocks

## Data Structures

### Provider Registry
Stores comprehensive provider information including capacity (total and available), pricing, reputation, data transferred, earnings balance, active status, location, and uptime rating.

### Consumer Registry
Maintains consumer account details including balance, total bandwidth consumed, reputation score, and purchase count.

### Session Registry
Tracks all bandwidth sessions with provider and consumer identities, bandwidth allocation and usage, block timestamps, pricing, costs, active status, and quality ratings.

### Performance Analytics
Aggregates provider performance data by time periods including data delivered, average quality scores, session counts, and uptime statistics.

## Key Functions

### Provider Functions

**register-provider**
- Registers a new bandwidth provider
- Parameters: capacity (uint), price (uint), location (string-ascii 50)
- Returns: success boolean

**update-provider-settings**
- Updates provider configuration
- Parameters: new-price (optional uint), new-capacity (optional uint), new-status (optional bool)
- Returns: success boolean

**withdraw-earnings**
- Withdraws provider earnings to wallet
- Parameters: amount (uint)
- Returns: success boolean

### Consumer Functions

**register-consumer**
- Registers a new consumer with initial deposit
- Parameters: deposit (uint)
- Returns: success boolean

**add-funds**
- Adds funds to consumer balance
- Parameters: amount (uint)
- Returns: success boolean

**start-session**
- Initiates a bandwidth session with a provider
- Parameters: provider (principal), bandwidth (uint)
- Returns: session ID (uint)

**end-session**
- Completes a bandwidth session and processes payment
- Parameters: id (uint), megabytes-used (uint)
- Returns: total cost (uint)

**rate-session**
- Submits quality rating for completed session
- Parameters: id (uint), rating (uint)
- Returns: success boolean

### Administrative Functions

**set-marketplace-status**
- Enables or disables marketplace operations
- Parameters: enabled (bool)
- Restricted to: admin only

**withdraw-platform-fees**
- Withdraws accumulated platform fees
- Parameters: amount (uint)
- Restricted to: admin only

### Read-Only Functions

**get-provider-info**
- Retrieves provider profile data
- Parameters: provider (principal)

**get-consumer-info**
- Retrieves consumer account data
- Parameters: consumer (principal)

**get-session-info**
- Retrieves bandwidth session details
- Parameters: id (uint)

**get-platform-stats**
- Returns marketplace-wide statistics including provider count, consumer count, completed sessions, revenue, and enabled status

**get-active-session**
- Retrieves user's active session information
- Parameters: user (principal)

**calculate-cost**
- Calculates total cost for bandwidth usage
- Parameters: megabytes (uint), price (uint)

**calculate-fee**
- Calculates platform commission from transaction amount
- Parameters: amount (uint)

**can-fulfill-request**
- Verifies if provider can fulfill bandwidth request
- Parameters: provider (principal), bandwidth (uint)

## Error Codes

### Authorization Errors
- ERR-UNAUTHORIZED-ACCESS (100): Unauthorized operation attempt
- ERR-ADMIN-ONLY-FUNCTION (101): Admin-restricted function called by non-admin

### Payment Errors
- ERR-INVALID-PAYMENT-AMOUNT (102): Invalid payment amount provided
- ERR-INSUFFICIENT-ACCOUNT-BALANCE (103): Insufficient account balance
- ERR-TRANSFER-OPERATION-FAILED (104): Transfer operation failed

### Account Errors
- ERR-PROVIDER-ACCOUNT-NOT-FOUND (105): Provider account does not exist
- ERR-CONSUMER-ACCOUNT-NOT-FOUND (106): Consumer account does not exist
- ERR-PROVIDER-ALREADY-REGISTERED (107): Provider already registered

### Session Errors
- ERR-BANDWIDTH-SESSION-NOT-FOUND (108): Session does not exist
- ERR-USER-HAS-ACTIVE-SESSION (109): User already has active session
- ERR-SESSION-ALREADY-COMPLETED (110): Session already completed
- ERR-SESSION-IDENTIFIER-INVALID (111): Invalid session identifier

### Validation Errors
- ERR-BANDWIDTH-AMOUNT-INVALID (112): Invalid bandwidth amount
- ERR-QUALITY-RATING-OUT-OF-RANGE (113): Rating outside valid range
- ERR-RATING-ALREADY-SUBMITTED (114): Rating already submitted for session
- ERR-LOCATION-STRING-INVALID (115): Invalid location string format

### Business Rule Errors
- ERR-REPUTATION-BELOW-THRESHOLD (116): Reputation below minimum threshold
- ERR-INSUFFICIENT-BANDWIDTH-AVAILABLE (117): Provider has insufficient bandwidth
- ERR-MARKETPLACE-CURRENTLY-DISABLED (118): Marketplace operations disabled

## Usage Flow

### For Providers
1. Call register-provider with capacity, price per MB, and location
2. System assigns initial reputation score of 75
3. Consumers can discover and connect to your service
4. Receive automated payments after session completion
5. Build reputation through quality service delivery
6. Withdraw earnings at any time

### For Consumers
1. Call register-consumer with initial STX deposit
2. Browse available providers based on capacity, price, and reputation
3. Call start-session to initiate bandwidth usage
4. Use allocated bandwidth during active session
5. Either party calls end-session with actual usage amount
6. Payment automatically processed with 2.5% platform fee
7. Rate the session to help maintain provider quality

## Security Considerations

- All financial transactions are processed through the Stacks blockchain
- Provider and consumer identities are verified using principal addresses
- Active session tracking prevents concurrent sessions
- Reputation requirements ensure quality marketplace participants
- Administrative functions restricted to contract deployer
- Automatic payment distribution minimizes trust requirements

## Performance Tracking

The contract maintains detailed performance analytics aggregated by provider and time period (1,000 block intervals), including:
- Total data delivered
- Average quality ratings
- Session counts
- Uptime statistics