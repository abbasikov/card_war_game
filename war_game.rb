#!/usr/bin/env ruby

  class Card
    RANKS = %w[2 3 4 5 6 7 8 9 10 J Q K A].freeze
    SUITS = %w[♠ ♥ ♦ ♣].freeze
    
    attr_reader :rank, :suit, :value

    def initialize(rank, suit)
      @rank = rank
      @suit = suit
      @value = RANKS.index(rank) + 2 # 2 = 2, 3 = 3, ..., A = 14
    end
    
    def to_s
      "#{rank}#{suit}"
    end
  end
  
  class Deck
    def initialize
      @cards = []
      Card::RANKS.each do |rank|
        Card::SUITS.each do |suit|
          @cards << Card.new(rank, suit)
        end
      end
      shuffle!
    end
    
    def shuffle!
      @cards.shuffle!
    end
    
    def deal(num_players)
      cards_per_player = @cards.size / num_players
      players = Array.new(num_players) { [] }
      
      @cards.each_with_index do |card, index|
        players[index % num_players] << card
      end
      
      players
    end
  end
  
  class Player
    attr_accessor :cards, :name
    attr_reader :eliminated
    
    def initialize(name, cards = [])
      @name = name
      @cards = cards
      @eliminated = false
    end
    
    def has_cards?
      !@cards.empty?
    end
    
    def draw_card
      return nil if @cards.empty?
      @cards.shift
    end
    
    def add_cards(new_cards)
      @cards.concat(new_cards)
    end
    
    def eliminate!
      @eliminated = true
      @cards.clear
    end
    
    def cards_count
      @cards.size
    end
  end
  
  class WarGame
    MAX_ROUNDS = 10000 # Prevent infinite games
    
    def initialize(num_players = 2)
      unless [2, 4].include?(num_players)
        raise ArgumentError, "Only 2 or 4 players supported"
      end
      
      @num_players = num_players
      @players = []
      @round_count = 0
      @game_over = false
      @winner = nil
      
      setup_game
    end
    
    def play
      puts "=== WAR CARD GAME ==="
      puts "Players: #{@num_players}"
      puts "Cards per player: #{52 / @num_players}"
      puts
      
      display_initial_state
      puts "Starting game... Press Ctrl+C to stop"
      puts
      
      until @game_over || @round_count >= MAX_ROUNDS
        play_round
        check_game_state
        @round_count += 1
        
        # Show detailed state every 100 rounds
        if @round_count % 100 == 0
          display_game_state
        end
        
        # Small delay to make it readable
        sleep(0.05) if @round_count <= 50
      end

      display_final_result
    end
    
    private
    
    def setup_game
      deck = Deck.new
      dealt_cards = deck.deal(@num_players)
      
      @num_players.times do |i|
        @players << Player.new("Player #{i + 1}", dealt_cards[i])
      end
    end
    
    def play_round
      active_players = @players.reject(&:eliminated)
      return if active_players.size <= 1
      
      cards_in_play = []
      player_cards = {}
      war_count = 0
      round_log = []
      
      # Each player plays their top card
      active_players.each do |player|
        if player.has_cards?
          card = player.draw_card
          cards_in_play << card
          player_cards[player] = [card]
        end
      end
      
      # Show the round start with cards
      played_cards = active_players.map do |player|
        card = player_cards[player]&.first
        "#{player.name}: #{card}" if card
      end.compact.join(", ")
      round_log << "Round #{@round_count + 1}: #{played_cards}"
      
      # Find the highest card value in this round
      max_card_value = player_cards.values.map(&:first).map(&:value).max
      
      # Find all players with the highest card value
      potential_war_participants = player_cards.select { |player, cards| cards.first.value == max_card_value }.keys

      # If only one player has the highest card, they win immediately
      if potential_war_participants.size == 1
        winner = potential_war_participants.first
        all_cards_in_play = player_cards.values.flatten
        winner.add_cards(all_cards_in_play.shuffle)
        round_log << "🏆 #{winner.name} wins #{all_cards_in_play.size} cards! (#{winner.cards_count} total)"
      else
        # Multiple players have the same highest card - check if they can participate in war
        # Filter out players who don't have enough cards to participate in war (need at least 1 additional card)
        war_participants = potential_war_participants.select { |player| player.cards_count >= 1 }

        # If no players can participate in war, the player with most cards wins
        if war_participants.empty?
          winner = potential_war_participants.max_by { |p| p.cards_count }
          all_cards_in_play = player_cards.values.flatten
          winner.add_cards(all_cards_in_play.shuffle)
          round_log << "🏆 #{winner.name} wins #{all_cards_in_play.size} cards! (most cards wins) (#{winner.cards_count} total)"
        else
          round_log << "⚔️  WAR! (Round #{@round_count + 1})"
          
          # Handle war between the tied players
          war_winner = handle_war(war_participants, player_cards, round_log)
          
          if war_winner
            all_cards_in_play = player_cards.values.flatten
            initial_cards = active_players.size
            war_cards = all_cards_in_play.size - initial_cards
            
            war_winner.add_cards(all_cards_in_play.shuffle)
            
            if war_cards > 0
              round_log << "🏆 #{war_winner.name} wins #{all_cards_in_play.size} cards! (#{initial_cards} initial + #{war_cards} war cards) (#{war_winner.cards_count} total)"
            else
              round_log << "🏆 #{war_winner.name} wins #{all_cards_in_play.size} cards! (#{war_winner.cards_count} total)"
            end
          end
        end
      end
      
      # Eliminate players with no cards
      @players.each do |player|
        if !player.eliminated && !player.has_cards?
          round_log << "💀 #{player.name} eliminated! (no cards left)"
          player.eliminate!
        end
      end
      
      # Display the round log
      puts round_log.join("\n")
      
      # Show current card counts
      active_players = @players.reject(&:eliminated)
      progress = active_players.map { |p| "#{p.name}:#{p.cards_count}" }.join(" | ")
      puts "Round #{@round_count + 1}: #{progress}"
      puts
    end
    
    def handle_war(war_participants, player_cards, round_log)
      war_count = 0
      current_participants = war_participants.dup
      
      loop do
        war_count += 1
        
        if war_count == 1
          # First war already declared above, don't repeat
        elsif war_count <= 3
          round_log << "⚔️  WAR x#{war_count}! (Round #{@round_count + 1})"
        end
        
        # Safety check to prevent infinite wars
        if war_count > 10
          round_log << "🚨 Too many wars! Determining winner by remaining cards..."
          break
        end
        
        # Remove participants who can't continue the war
        current_participants.reject! { |p| !p.has_cards? }
        
        break if current_participants.size <= 1
        
        # Each participant puts down 3 face-down + 1 face-up
        war_cards_log = []
        
        current_participants.each do |player|
          war_contribution = []
          available_cards = player.cards_count

          # Determine how many face-down and face-up cards to draw
          if available_cards >= 4
            # Standard war: 1 face-up + 3 face-down
            face_up_count = 1
            face_down_count = 3
          elsif available_cards < 4
            # 1 face-up + remaining face-down
            face_up_count = 1
            face_down_count = available_cards - face_up_count
          end

          # Draw face-down cards
          face_down_count.times do
            if player.has_cards?
              war_contribution << player.draw_card
            else
              break
            end
          end
          
          # Draw face-up card
          if player.has_cards?
            face_up_card = player.draw_card
            war_contribution << face_up_card
            
            # Add all war cards to player's contribution
            player_cards[player].concat(war_contribution)
            
            # Log the war cards
            face_down = war_contribution[0...-1].map { |c| "🂠" }.join(" ")
            face_up = face_up_card.to_s
            war_cards_log << "#{player.name}: #{face_down} #{face_up}"
          else
            # Player runs out of cards during war
            if war_contribution.any?
              face_up_card = war_contribution.last
              player_cards[player].concat(war_contribution)
              
              face_down = war_contribution[0...-1].map { |c| "🂠" }.join(" ")
              face_up = face_up_card.to_s
              war_cards_log << "#{player.name}: #{face_down} #{face_up} (ran out of cards)"
            else
              round_log << "💀 #{player.name} eliminated! (out of cards during war)"
              player.eliminate!
              current_participants.delete(player)
            end
          end
        end
        
        # Show war cards if any were played
        if war_cards_log.any?
          round_log << "  War cards: #{war_cards_log.join(" | ")}"
        end
        
        # Check if we have a winner
        if current_participants.size == 1
          return current_participants.first
        end
        
        # Find the highest face-up card among remaining participants
        max_war_value = -1
        war_winner = nil
        
        current_participants.each do |player|
          cards = player_cards[player]
          next if cards.empty?
          
          last_card = cards.last
          if last_card && last_card.value > max_war_value
            max_war_value = last_card.value
            war_winner = player
          end
        end
        
        # Check if there's a clear winner (no ties)
        tied_players = current_participants.select do |player|
          cards = player_cards[player]
          cards.any? && cards.last.value == max_war_value
        end
        
        if tied_players.size == 1
          return war_winner
        end
        
        # Still tied, continue war with only the tied players
        current_participants = tied_players
      end
      
      # If we get here, return the last remaining participant or the one with most cards
      if current_participants.size == 1
        return current_participants.first
      else
        # Find participant with most cards as tiebreaker
        return current_participants.max_by { |p| p.cards_count }
      end
    end
    
    def check_game_state
      active_players = @players.reject(&:eliminated)
      
      if active_players.size <= 1
        @game_over = true
        @winner = active_players.first
      elsif active_players.size == 1 && active_players.first.cards_count == 52
        @game_over = true
        @winner = active_players.first
      end
    end
    
    def display_initial_state
      puts "Initial card distribution:"
      @players.each do |player|
        puts "#{player.name}: #{player.cards_count} cards"
      end
      puts
    end
    
    def display_game_state
      puts "\n--- Round #{@round_count} Status ---"
      @players.each do |player|
        status = player.eliminated ? "(eliminated)" : "#{player.cards_count} cards"
        puts "  #{player.name}: #{status}"
      end
      puts
    end
    
    def display_final_result
      puts "=== GAME OVER ==="
      puts "Rounds played: #{@round_count}"
      puts
      
      if @round_count >= MAX_ROUNDS
        puts "Game ended due to maximum round limit!"
        active_players = @players.reject(&:eliminated)
        if active_players.any?
          max_cards = active_players.map(&:cards_count).max
          leaders = active_players.select { |p| p.cards_count == max_cards }
          if leaders.size == 1
            puts "Winner by card count: #{leaders.first.name} (#{max_cards} cards)"
          else
            puts "Tie between: #{leaders.map { |p| "#{p.name} (#{p.cards_count})" }.join(', ')}"
          end
        end
      elsif @winner
        puts "🏆 Winner: #{@winner.name}!"
        puts "Final card count: #{@winner.cards_count}"
      else
        puts "No winner determined."
      end

      puts
      puts "Final standings:"
      @players.sort_by { |p| [-p.cards_count, p.name] }.each_with_index do |player, index|
        status = player.eliminated ? "eliminated" : "#{player.cards_count} cards"
        puts "#{index + 1}. #{player.name}: #{status}"
      end
    end
  end

  # Main execution
  if __FILE__ == $0
    puts "Welcome to WAR!"
    print "Enter number of players (2 or 4): "
    
    begin
      num_players = gets.chomp.to_i
      game = WarGame.new(num_players)
      game.play
    rescue ArgumentError => e
      puts "Error: #{e.message}"
      puts "Please restart and choose 2 or 4 players."
    rescue Interrupt
      puts "\nGame interrupted. Thanks for playing!"
    end
  end