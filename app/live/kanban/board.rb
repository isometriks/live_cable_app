module Live
  module Kanban
    # A board of three lanes. Each lane is its own loop whose body is only a
    # live(...) call, so a card that changes lanes is moved, child component
    # and all, rather than rebuilt: its votes and the notes typed into it stay.
    class Board < LiveCable::Component
      LANES = { "todo" => "To do", "doing" => "Doing", "done" => "Done" }.freeze

      reactive :lanes, -> { Board.starting_lanes }, shared: true
      reactive :next_id, -> { 4 }, shared: true

      actions :add

      def self.starting_lanes
        {
          "todo" => [{ "id" => 1, "title" => "Write the release notes" }, { "id" => 2, "title" => "Record a demo" }],
          "doing" => [{ "id" => 3, "title" => "Review the kanban example" }],
          "done" => []
        }
      end

      def add(params)
        title = params[:title].to_s.strip
        return if title.empty?

        lanes["todo"] << { "id" => next_id, "title" => title }
        self.next_id += 1
      end
    end
  end
end
