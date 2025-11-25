# ExplorerAtlas

A blockchain-based reward system for exploration milestones across open-world games. Players earn rewards by discovering secrets across multiple worlds, unlocking explorer titles and map skins for comprehensive exploration achievements.

## Overview

ExplorerAtlas is a Clarity smart contract built on the Stacks blockchain that gamifies exploration in open-world games. The contract tracks player discoveries across multiple game worlds, awards titles based on exploration milestones, and unlocks cosmetic map skins as players complete entire worlds.

## Features

### World Management
- Register and manage multiple game worlds
- Define secret locations within each world
- Track total secrets per world
- Activate/deactivate worlds dynamically

### Player Progress Tracking
- Record individual secret discoveries
- Track total discoveries across all worlds
- Monitor world completion status
- Maintain player statistics and activity history

### Reward System

#### Explorer Titles
Players earn titles based on total secrets discovered:
- **Bronze Explorer**: 10 secrets discovered
- **Silver Explorer**: 25 secrets discovered
- **Gold Explorer**: 50 secrets discovered
- **Master Explorer**: 100 secrets discovered

#### Map Skins
Cosmetic rewards unlocked by completing entire worlds:
- **Ancient Map**: Complete 1 world
- **Celestial Map**: Complete 3 worlds
- **Legendary Map**: Complete 5 worlds

### Customization
- Set active title from earned titles
- Equip unlocked map skins
- Display achievements across games

## Technical Specifications

### Blockchain
- **Platform**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0

### Data Structures

#### Worlds
- World ID (unique identifier)
- Name (up to 50 characters)
- Total secrets count
- Active status
- Creator principal

#### Secrets
- Secret ID (unique identifier)
- World ID association
- Name (up to 100 characters)
- Difficulty rating
- Active status

#### Player Data
- Total discoveries count
- Worlds completed count
- Active since block height
- Discovery history (per secret)
- World completion progress
- Earned titles and unlocked skins
- Active title and skin selection

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-WORLD-NOT-FOUND | World or secret does not exist |
| u102 | ERR-ALREADY-DISCOVERED | Secret already discovered by player |
| u103 | ERR-INVALID-WORLD | World is inactive or invalid |
| u104 | ERR-MILESTONE-NOT-REACHED | Milestone requirements not met |
| u105 | ERR-TITLE-NOT-UNLOCKED | Title not earned by player |
| u106 | ERR-SKIN-NOT-UNLOCKED | Skin not unlocked by player |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/ExplorerAtlas.git
cd ExplorerAtlas
```

2. Navigate to the contract directory:
```bash
cd ExplorerAtlas_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Game Developers (Contract Owner)

#### Register a New Game World
```clarity
(contract-call? .ExplorerAtlas register-world "Mystic Forest")
```

#### Add Secrets to a World
```clarity
;; Add a secret to world ID 1 with difficulty rating
(contract-call? .ExplorerAtlas add-secret u1 "Hidden Cave Behind Waterfall" u3)
(contract-call? .ExplorerAtlas add-secret u1 "Ancient Tree Hollow" u2)
(contract-call? .ExplorerAtlas add-secret u1 "Forgotten Shrine" u5)
```

#### Deactivate a World
```clarity
(contract-call? .ExplorerAtlas deactivate-world u1)
```

### For Players

#### Discover a Secret
```clarity
;; Record discovery of secret ID 1
(contract-call? .ExplorerAtlas discover-secret u1)
```

#### Set Active Title
```clarity
;; Equip Bronze Explorer title (ID 1)
(contract-call? .ExplorerAtlas set-active-title u1)
```

#### Set Active Map Skin
```clarity
;; Equip Ancient Map skin (ID 1)
(contract-call? .ExplorerAtlas set-active-skin u1)
```

#### Query Player Stats
```clarity
;; Get your exploration statistics
(contract-call? .ExplorerAtlas get-player-stats tx-sender)
```

#### Check World Progress
```clarity
;; Check progress in world ID 1
(contract-call? .ExplorerAtlas get-world-progress tx-sender u1)
```

#### Verify Title Ownership
```clarity
;; Check if you have Bronze Explorer title
(contract-call? .ExplorerAtlas get-player-title tx-sender u1)
```

## Contract Functions Documentation

### Public Functions

#### Admin Functions (Contract Owner Only)

##### `register-world`
Register a new game world for exploration.

**Parameters:**
- `name` (string-ascii 50): Name of the world

**Returns:** `(ok uint)` - World ID

**Example:**
```clarity
(contract-call? .ExplorerAtlas register-world "Desert Oasis")
```

##### `add-secret`
Add a secret location to an existing world.

**Parameters:**
- `world-id` (uint): ID of the world
- `name` (string-ascii 100): Name/description of the secret
- `difficulty` (uint): Difficulty rating

**Returns:** `(ok uint)` - Secret ID

**Example:**
```clarity
(contract-call? .ExplorerAtlas add-secret u1 "Buried Treasure" u4)
```

##### `deactivate-world`
Deactivate a world (prevents new discoveries).

**Parameters:**
- `world-id` (uint): ID of the world to deactivate

**Returns:** `(ok bool)`

#### Player Functions

##### `discover-secret`
Record a secret discovery. Automatically updates player stats, checks for title awards, and tracks world completion.

**Parameters:**
- `secret-id` (uint): ID of the secret discovered

**Returns:** `(ok bool)`

**Side Effects:**
- Increments total discoveries
- Awards titles when milestones are reached
- Updates world completion progress
- Awards map skins when worlds are completed

##### `set-active-title`
Set your active explorer title (must be unlocked).

**Parameters:**
- `title-id` (uint): ID of the title to activate

**Returns:** `(ok bool)`

##### `set-active-skin`
Equip a map skin (must be unlocked).

**Parameters:**
- `skin-id` (uint): ID of the skin to equip

**Returns:** `(ok bool)`

### Read-Only Functions

##### `get-world`
Retrieve world information.

**Parameters:**
- `world-id` (uint): World ID

**Returns:** `(ok (optional world-data))`

##### `get-secret`
Retrieve secret information.

**Parameters:**
- `secret-id` (uint): Secret ID

**Returns:** `(ok (optional secret-data))`

##### `get-player-stats`
Get player's overall statistics.

**Parameters:**
- `player` (principal): Player's address

**Returns:** `(ok (optional stats))`
- `total-discoveries`: Total secrets found
- `worlds-completed`: Number of worlds completed
- `active-since`: Block height when player started

##### `has-discovered-secret`
Check if a player has discovered a specific secret.

**Parameters:**
- `player` (principal): Player's address
- `secret-id` (uint): Secret ID

**Returns:** `(ok bool)`

##### `get-world-progress`
Get player's progress in a specific world.

**Parameters:**
- `player` (principal): Player's address
- `world-id` (uint): World ID

**Returns:** `(ok (optional progress))`
- `secrets-found`: Number of secrets found in this world
- `completed`: Whether all secrets are found
- `completion-date`: Block height when completed

##### `get-player-title`
Check if player has earned a specific title.

**Parameters:**
- `player` (principal): Player's address
- `title-id` (uint): Title ID

**Returns:** `(ok (optional title))`

##### `get-player-skin`
Check if player has unlocked a specific skin.

**Parameters:**
- `player` (principal): Player's address
- `skin-id` (uint): Skin ID

**Returns:** `(ok (optional skin))`

##### `get-active-title`
Get player's currently active title.

**Parameters:**
- `player` (principal): Player's address

**Returns:** `(ok (optional uint))` - Active title ID

##### `get-active-skin`
Get player's currently equipped skin.

**Parameters:**
- `player` (principal): Player's address

**Returns:** `(ok (optional uint))` - Active skin ID

##### `get-total-worlds`
Get the total number of registered worlds.

**Returns:** `(ok uint)`

##### `get-total-secrets`
Get the total number of secrets across all worlds.

**Returns:** `(ok uint)`

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract and test functions:
```clarity
(contract-call? .ExplorerAtlas register-world "Test World")
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet deployments show --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Setup

After deployment, the contract owner should:

1. Register initial game worlds
2. Add secret locations to each world
3. Set appropriate difficulty ratings
4. Test discovery mechanics with test accounts
5. Monitor contract interactions

## Security Considerations

### Access Control
- Only the contract owner can register worlds and add secrets
- Players can only interact with their own progress and rewards
- World deactivation prevents new discoveries but preserves existing data

### Data Integrity
- Secret discoveries are immutable once recorded
- Double-discovery prevention ensures fair progression
- Title and skin awards are permanent once earned

### Best Practices

1. **World Management**
   - Thoroughly test worlds before activation
   - Verify secret counts match actual game content
   - Use deactivation for deprecated content rather than deletion

2. **Secret Configuration**
   - Use meaningful names for easy identification
   - Set difficulty ratings consistently
   - Ensure secrets are discoverable in the actual game

3. **Integration Guidelines**
   - Validate game state before calling `discover-secret`
   - Implement off-chain verification to prevent cheating
   - Cache read-only queries to minimize blockchain calls
   - Handle errors gracefully in your game client

4. **Player Experience**
   - Display clear milestone progress toward next title
   - Show world completion percentage
   - Notify players immediately when rewards are earned
   - Allow players to preview locked titles and skins

### Known Limitations

- Contract owner is set at deployment and cannot be changed
- Title and skin definitions are hardcoded (not extensible without contract upgrade)
- No mechanism to reset or transfer player progress
- Milestone thresholds are fixed constants

## Development Roadmap

Potential future enhancements:

- Multi-signature world registration
- Dynamic milestone configuration
- Player achievement badges (NFTs)
- Leaderboards and competitive rankings
- Seasonal exploration events
- World difficulty ratings
- Secret hints and clue systems
- Player-to-player title/skin trading

## License

This project is provided as-is for educational and commercial use. Please ensure compliance with applicable gaming and blockchain regulations in your jurisdiction.

## Support

For issues, questions, or contributions:

1. Open an issue on GitHub
2. Submit pull requests for improvements
3. Join our community discussions

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for gaming rewards.
