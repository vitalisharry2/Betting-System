# Decentralized Sports Betting Platform

A comprehensive smart contract system for creating and managing sports betting events on the Stacks blockchain. This contract supports multiple betting types including winner-take-all, proportional payouts, and fixed-odds betting with secure stake management and automated payout distribution.

## Features

- **Multiple Betting Types**: Support for winner-take-all, proportional payout, and fixed-odds betting mechanisms
- **Multi-Option Events**: Create betting events with up to 10 different options
- **Secure Stake Management**: Automated handling of user stakes and prize pools
- **Flexible Event Management**: Event organizers can create and manage betting events
- **Automated Payouts**: Winners can claim their rewards through the smart contract
- **Event Cancellation**: Ability to cancel events and process refunds before deadlines
- **Administrative Controls**: Contract administrator can resolve events and manage the platform

## Contract Architecture

### Data Structures

**Betting Events**: Each event contains:
- Event organizer and title
- Available betting options (up to 10)
- Total prize pool amount
- Betting status and deadline
- Resolved winners (up to 5)
- Payout mechanism type
- Optional betting odds

**User Stakes**: Individual user participation records including:
- Selected betting option
- Wagered amount

### Supported Betting Types

1. **Winner-Take-All**: Total prize pool divided equally among all winners
2. **Proportional Payout**: Payouts based on stake proportions (simplified implementation)
3. **Fixed-Odds**: Predetermined odds multipliers applied to winning stakes

## Public Functions

### Event Creation
```clarity
(create-betting-event event-title betting-options closing-block-height betting-type odds-configuration)
```
Creates a new betting event with specified parameters.

**Parameters:**
- `event-title`: Description of the betting event (max 256 characters)
- `betting-options`: List of available options to bet on (2-10 options)
- `closing-block-height`: Block height when betting closes
- `betting-type`: One of "winner-take-all", "proportional-payout", or "fixed-odds"
- `odds-configuration`: Optional odds list (required for fixed-odds betting)

### Placing Bets
```clarity
(place-betting-stake event-id selected-option stake-value)
```
Places a stake on a specific betting option.

**Parameters:**
- `event-id`: Unique identifier for the betting event
- `selected-option`: Index of the chosen betting option (1-based)
- `stake-value`: Amount to stake in microSTX

### Event Management
```clarity
(close-betting-period event-id)
```
Closes betting for an event (callable by event organizer or administrator after deadline).

```clarity
(cancel-betting-event event-id)
```
Cancels an event and processes refunds (only before deadline, by event organizer).

```clarity
(resolve-betting-event event-id winning-selections)
```
Resolves an event with winning options (administrator only).

### Claiming Rewards
```clarity
(claim-betting-winnings event-id)
```
Allows winners to claim their payouts after event resolution.

## Read-Only Functions

- `get-betting-event`: Retrieve event details
- `get-user-stake-info`: Get user's stake information for an event
- `get-current-blockchain-height`: Current block height
- `get-next-event-id`: Next available event ID
- `get-supported-bet-types`: List of supported betting mechanisms

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| 101 | ERR-BETTING-EVENT-EXISTS | Event already exists |
| 102 | ERR-BETTING-EVENT-NOT-FOUND | Event does not exist |
| 103 | ERR-BETTING-PERIOD-CLOSED | Betting is no longer active |
| 104 | ERR-INSUFFICIENT-BALANCE | Not enough STX balance |
| 105 | ERR-EVENT-ALREADY-RESOLVED | Event winners already determined |
| 106 | ERR-BETTING-STILL-ACTIVE | Cannot close event before deadline |
| 107 | ERR-EVENT-NOT-CANCELABLE | Event cannot be cancelled |
| 108 | ERR-INVALID-BETTING-OPTIONS | Invalid betting options provided |
| 109 | ERR-INVALID-CLOSING-BLOCK | Invalid closing block height |
| 110 | ERR-UNSUPPORTED-BET-TYPE | Betting type not supported |
| 111 | ERR-BETTING-ODDS-REQUIRED | Odds required for this bet type |
| 112 | ERR-INVALID-BETTING-OPTION | Selected option does not exist |
| 113 | ERR-BETTING-DEADLINE-PASSED | Betting deadline has passed |
| 114 | ERR-NO-WINNING-SELECTIONS | No winners specified |
| 115 | ERR-TOO-MANY-WINNERS | Maximum 5 winners allowed |
| 116 | ERR-INVALID-WINNER-SELECTION | Invalid winner selection |
| 117 | ERR-USER-NOT-WINNER | User did not win |
| 118 | ERR-REFUND-TRANSACTION-FAILED | Refund transaction failed |
| 119 | ERR-REFUND-IN-PROGRESS | Refund already processed |
| 120 | ERR-EMPTY-EVENT-DESCRIPTION | Event title cannot be empty |
| 121 | ERR-INVALID-STAKE-VALUE | Stake value must be greater than 0 |

## Usage Examples

### Creating a Winner-Take-All Event
```clarity
(create-betting-event 
  "NBA Finals Game 7 Winner" 
  (list "Lakers" "Celtics") 
  u1000000 
  "winner-take-all" 
  none)
```

### Creating a Fixed-Odds Event
```clarity
(create-betting-event 
  "World Cup Final Result" 
  (list "Team A Win" "Draw" "Team B Win") 
  u2000000 
  "fixed-odds" 
  (some (list u200 u300 u150)))
```

### Placing a Bet
```clarity
(place-betting-stake u0 u1 u1000000) ;; Bet 1 STX on option 1 of event 0
```

### Claiming Winnings
```clarity
(claim-betting-winnings u0) ;; Claim winnings from event 0
```

## Security Considerations

- Only the contract administrator can resolve betting events
- Event organizers can only cancel events before the betting deadline
- All stakes are held securely in the contract until resolution or cancellation
- Users can only claim winnings for events where they selected winning options
- Automatic validation prevents invalid betting options and timing conflicts