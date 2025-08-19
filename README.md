# War Card Game

## 🎮 How to Play

### Prerequisites
- Ruby (version 2.0 or higher)

### Running the Game

1. **Navigate to the project directory:**
   ```bash
   cd /path/to/war_game
   ```

2. **Run the game:**
   ```bash
   ruby war_game.rb
   ```

3. **Choose the number of players:**
   - Enter `2` for a 2-player game
   - Enter `4` for a 4-player game

4. **Watch the game unfold:**
   - The game will automatically play rounds
   - Press `Ctrl+C` to stop the game at any time

## 🃏 Game Rules

### Basic Rules
- Each player starts with 26 cards (2 players) or 13 cards (4 players)
- Players simultaneously reveal their top card
- The player with the highest card wins all cards in play
- Cards are shuffled and added to the winner's deck
- Game continues until one player has all 52 cards

### War Rules
- When multiple players have the same highest card, a **War** is declared
- Each tied player puts down:
  - **3 face-down cards** + **1 face-up card** (if they have 4+ cards)
  - **2 face-down cards** + **1 face-up card** (if they have 3 cards)
  - **1 face-down card** + **1 face-up card** (if they have 2 cards)
  - **1 face-up card only** (if they have 1 card)
- The player with the highest face-up card wins all cards in play
- If there's still a tie, the war continues with only the tied players

```

## 🎯 Game Features

- **Real-time logging**: See every card played and war action
- **Progress tracking**: Card counts displayed after each round
- **Automatic elimination**: Players are removed when they run out of cards
- **Comprehensive statistics**: Final standings and round counts
- **Detailed war breakdown**: Shows initial cards vs war cards won
