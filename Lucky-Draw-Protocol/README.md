# Tiered Loot Box Protocol

A sophisticated random reward distribution system built on the Stacks blockchain using Clarity smart contracts. This protocol implements multiple rarity tiers, comprehensive inventory management, and secure item generation mechanics for blockchain-based gaming applications.

## Overview

The Tiered Loot Box Protocol enables users to purchase mystery boxes containing random rewards of varying rarity. Each box tier has different pricing and probability distributions for rewards, creating an engaging gamification mechanism for digital item distribution.

## Core Features

### Box System
- Four distinct box tiers: Common, Rare, Epic, and Legendary
- Each tier has unique pricing and drop rate probabilities
- Unopened boxes can be transferred between players
- Each box is tracked by a unique identifier

### Item Management
- Comprehensive item catalog with configurable attributes
- Supply-limited items with circulation tracking
- Rarity-based classification system
- Player inventory management across multiple item types

### Randomness Generation
- Pseudorandom number generation using entropy seeds
- Multiple entropy sources combined for unpredictability
- Deterministic reward calculation based on tier probabilities

### Administrative Controls
- Dynamic pricing adjustments for all tiers
- Item catalog expansion capabilities
- Probability matrix configuration
- Protocol pause/resume functionality
- Treasury management with withdrawal controls

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| u101 | ERR-INSUFFICIENT-BALANCE | Insufficient STX balance for operation |
| u102 | ERR-INVALID-ITEM-TYPE | Item identifier out of valid range |
| u103 | ERR-BOX-NOT-FOUND | Box identifier does not exist |
| u104 | ERR-ALREADY-CLAIMED | Box has already been opened |
| u105 | ERR-INVALID-PRICE-AMOUNT | Price value is invalid |
| u106 | ERR-INVALID-TIER-LEVEL | Tier level outside valid range (1-4) |
| u107 | ERR-SUPPLY-EXHAUSTED | Item maximum circulation reached |
| u108 | ERR-PAYMENT-TRANSFER-FAILED | STX transfer failed |
| u109 | ERR-INVALID-RECIPIENT-ADDRESS | Recipient address is invalid |
| u110 | ERR-PROTOCOL-SUSPENDED | Protocol is currently paused |
| u111 | ERR-INVALID-RARITY-VALUE | Rarity weight exceeds denominator |
| u112 | ERR-INVALID-DROP-RATE | Drop rate probability is invalid |
| u113 | ERR-ITEM-IDENTIFIER-EXISTS | Item ID already registered |
| u114 | ERR-INVALID-ITEM-VALUE | Item worth outside valid range |
| u115 | ERR-INVALID-SUPPLY-LIMIT | Supply limit outside valid range |
| u116 | ERR-INVALID-ENTROPY-SEED | Entropy seed outside valid range |
| u117 | ERR-INVALID-ITEM-NAME | Item name format is invalid |

## Tier Constants

- `tier-common`: u1
- `tier-rare`: u2
- `tier-epic`: u3
- `tier-legendary`: u4

## Validation Boundaries

- Maximum item value: 1,000,000,000,000 micro-STX
- Maximum item supply: 10,000 units
- Maximum entropy seed: 999,999,999
- Maximum item identifier: 1,000
- Maximum user box list size: 100 boxes
- Probability denominator: 10,000 (for percentage calculations)

## Data Structures

### Reward Box Registry
```clarity
{
    current-owner: principal,
    tier-level: uint,
    has-been-opened: bool,
    sequential-purchase-id: uint,
    global-mint-counter: uint
}
```

### Item Catalog
```clarity
{
    display-name: (string-ascii 64),
    tier-classification: uint,
    rarity-weight: uint,
    item-worth: uint,
    current-circulation: uint,
    maximum-circulation: uint
}
```

### Probability Distribution Matrix
Key: `{box-tier: uint, reward-tier: uint}`
Value: `uint` (probability out of 10,000)

## Public Functions

### User Functions

#### acquire-reward-box
```clarity
(define-public (acquire-reward-box (desired-tier uint)))
```
Purchase a loot box of the specified tier. Transfers STX from caller to contract and mints a new box.

**Parameters:**
- `desired-tier`: Box tier to purchase (1-4)

**Returns:** `(ok uint)` with the new box identifier

**Requirements:**
- Protocol must be active
- Valid tier level
- Sufficient STX balance
- Payment transfer succeeds

#### claim-box-contents
```clarity
(define-public (claim-box-contents (box-identifier uint)))
```
Open a loot box and receive a random reward item based on tier probabilities.

**Parameters:**
- `box-identifier`: ID of the box to open

**Returns:** `(ok uint)` with the awarded item identifier

**Requirements:**
- Protocol must be active
- Caller must own the box
- Box must not have been previously opened
- Item supply must be available

#### transfer-box-to-player
```clarity
(define-public (transfer-box-to-player (box-identifier uint) (recipient-address principal)))
```
Transfer an unopened box to another player.

**Parameters:**
- `box-identifier`: ID of the box to transfer
- `recipient-address`: Principal receiving the box

**Returns:** `(ok true)`

**Requirements:**
- Protocol must be active
- Caller must own the box
- Box must not have been opened
- Recipient cannot be sender or contract

### Administrative Functions

#### modify-tier-pricing
```clarity
(define-public (modify-tier-pricing (tier-level uint) (updated-price uint)))
```
Update the STX price for a specific box tier.

**Parameters:**
- `tier-level`: Tier to modify (1-4)
- `updated-price`: New price in micro-STX

**Returns:** `(ok true)`

**Requirements:**
- Caller must be contract owner
- Valid tier level
- Price must be greater than zero

#### register-new-item
```clarity
(define-public (register-new-item (item-identifier uint) (item-name (string-ascii 64)) (tier-level uint) (rarity-value uint) (worth uint) (supply-cap uint)))
```
Add a new item to the catalog.

**Parameters:**
- `item-identifier`: Unique item ID (1-1000)
- `item-name`: Display name (1-64 characters)
- `tier-level`: Item tier classification (1-4)
- `rarity-value`: Rarity weight (≤10,000)
- `worth`: Item value in micro-STX
- `supply-cap`: Maximum circulation (1-10,000)

**Returns:** `(ok true)`

**Requirements:**
- Caller must be contract owner
- Item ID must not exist
- All parameters must be within valid ranges

#### adjust-drop-probability
```clarity
(define-public (adjust-drop-probability (box-tier uint) (reward-tier uint) (probability-value uint)))
```
Modify the probability matrix for reward distribution.

**Parameters:**
- `box-tier`: Box tier level (1-4)
- `reward-tier`: Reward tier level (1-4)
- `probability-value`: Probability out of 10,000

**Returns:** `(ok true)`

**Requirements:**
- Caller must be contract owner
- Valid tier levels
- Probability must be ≤10,000

#### toggle-protocol-state
```clarity
(define-public (toggle-protocol-state))
```
Pause or resume the protocol.

**Returns:** `(ok bool)` with new active state

**Requirements:**
- Caller must be contract owner

#### extract-protocol-funds
```clarity
(define-public (extract-protocol-funds (withdrawal-amount uint) (destination-address principal)))
```
Withdraw STX from contract treasury.

**Parameters:**
- `withdrawal-amount`: Amount in micro-STX to withdraw
- `destination-address`: Recipient principal

**Returns:** `(ok true)`

**Requirements:**
- Caller must be contract owner
- Sufficient contract balance
- Valid destination address

#### delegate-ownership
```clarity
(define-public (delegate-ownership (successor-address principal)))
```
Transfer contract ownership to a new principal.

**Parameters:**
- `successor-address`: New owner principal

**Returns:** `(ok true)`

**Requirements:**
- Caller must be contract owner
- Valid successor address

#### refresh-entropy-seed
```clarity
(define-public (refresh-entropy-seed (fresh-seed uint)))
```
Update the entropy seed for randomness generation.

**Parameters:**
- `fresh-seed`: New seed value (1-999,999,999)

**Returns:** `(ok true)`

**Requirements:**
- Caller must be contract owner
- Valid seed value

## Read-Only Functions

#### fetch-box-details
```clarity
(define-read-only (fetch-box-details (box-identifier uint)))
```
Retrieve complete metadata for a specific box.

#### fetch-item-metadata
```clarity
(define-read-only (fetch-item-metadata (item-identifier uint)))
```
Retrieve complete metadata for a specific item.

#### fetch-player-boxes
```clarity
(define-read-only (fetch-player-boxes (player-address principal)))
```
Get the list of box IDs owned by a player.

#### fetch-player-item-count
```clarity
(define-read-only (fetch-player-item-count (player-address principal) (item-identifier uint)))
```
Get the quantity of a specific item owned by a player.

#### fetch-tier-price
```clarity
(define-read-only (fetch-tier-price (tier-level uint)))
```
Get the current STX price for a box tier.

#### fetch-protocol-metrics
```clarity
(define-read-only (fetch-protocol-metrics))
```
Retrieve comprehensive protocol statistics including:
- Total boxes sold
- Total revenue collected
- Contract STX balance
- Protocol pause state
- Contract owner
- Current entropy seed

#### fetch-probability-rate
```clarity
(define-read-only (fetch-probability-rate (box-tier uint) (reward-tier uint)))
```
Get the probability value for a specific box-reward tier combination.

#### verify-box-ownership
```clarity
(define-read-only (verify-box-ownership (box-identifier uint) (player-address principal)))
```
Check if a player owns a specific box.

#### fetch-item-circulation
```clarity
(define-read-only (fetch-item-circulation (item-identifier uint)))
```
Get the current circulation count for an item.

## Initial Configuration

The protocol initializes with the following default configuration:

### Default Pricing
- Common boxes: 1 STX (1,000,000 micro-STX)
- Rare boxes: 5 STX
- Epic boxes: 15 STX
- Legendary boxes: 50 STX

### Default Item Catalog
1. Common Sword (Common tier, 1,000 max supply)
2. Rare Shield (Rare tier, 500 max supply)
3. Epic Armor (Epic tier, 100 max supply)
4. Legendary Weapon (Legendary tier, 25 max supply)

### Default Drop Rates

**Common Boxes:**
- Common rewards: 95%
- Rare rewards: 4.5%
- Epic rewards: 0.45%
- Legendary rewards: 0.05%

**Rare Boxes:**
- Common rewards: 60%
- Rare rewards: 32%
- Epic rewards: 7%
- Legendary rewards: 1%

**Epic Boxes:**
- Common rewards: 30%
- Rare rewards: 40%
- Epic rewards: 25%
- Legendary rewards: 5%

**Legendary Boxes:**
- Common rewards: 10%
- Rare rewards: 30%
- Epic rewards: 40%
- Legendary rewards: 20%