module Live
  module Kanban
    # One card. It moves itself between lanes through the board's shared
    # lanes, and keeps its own votes; its notes box isn't bound to anything,
    # so only the page holds what was typed into it.
    class Card < LiveCable::Component
      reactive :card, -> { {} }
      reactive :lanes, -> { Board.starting_lanes }, shared: true
      reactive :votes, -> { 0 }

      actions :move, :vote

      def move(params)
        to = params[:to].to_s
        from = lane
        return if from.nil? || from == to || !Board::LANES.key?(to)

        moving = lanes[from].find { |each| each["id"] == card["id"] }
        lanes[from].delete(moving)
        lanes[to] << moving
      end

      def vote
        self.votes += 1
      end

      def lane
        Board::LANES.keys.find { |name| lanes[name].any? { |each| each["id"] == card["id"] } }
      end

      def other_lanes
        Board::LANES.reject { |name, _| name == lane }
      end
    end
  end
end
