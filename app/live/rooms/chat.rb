module Live
  module Rooms
    # A chat whose messages are a collection stream: the server keeps none of
    # them, and each new, edited or deleted message reaches the page as one
    # row op.
    class Chat < LiveCable::Component
      PAGE = 50
      TYPING_TIMEOUT = 4.seconds
      TYPING_INTERVAL = 2.seconds

      reactive :room_id
      reactive :oldest_id, ->(chat) { chat.latest_page_start }
      reactive :draft, -> { "" }, writable: true
      reactive :error
      reactive :editing_id
      reactive :unread, -> { {} }
      reactive :typists, -> { {} }

      stream :messages, ->(chat) { chat.window }

      actions :switch_room, :load_earlier, :send_message, :edit_message, :cancel_edit, :save_edit, :delete_message

      before_dispatch :announce_typing, if: -> { current_dispatch.reactive? && current_dispatch.name == :draft }

      after_connect do
        join_room
        stream_from(Room::ACTIVITY_CHANNEL, coder: ActiveSupport::JSON) { |payload| count_unread(payload) }
        dispatch_event "chat:room-opened"
      end

      def rooms = Room.order(:name).to_a

      def room = Room.find(room_id)

      # The rows of a full render: everything from the oldest page loaded on.
      def window
        scope = room_messages.order(:id)
        oldest_id ? scope.where(id: oldest_id..) : scope
      end

      def latest_page_start = room_messages.order(id: :desc).offset(PAGE - 1).pick(:id) || room_messages.minimum(:id)

      def earlier_messages? = oldest_id.present? && room_messages.where(id: ...oldest_id).exists?

      def mine?(message) = viewer_id.present? && message.user_id == viewer_id

      def editing?(message) = editing_id == message.id

      def typing_text
        names = typists.values.map { |typist| typist["name"] }
        case names.size
        when 0 then nil
        when 1 then "#{names.first} is typing…"
        else "#{names.to_sentence} are typing…"
        end
      end

      def switch_room(params)
        id = Room.find(params[:room_id]).id
        return if id == room_id

        stop_stream_from(Room.channel(room_id))
        self.room_id = id
        self.oldest_id = latest_page_start
        self.editing_id = nil
        self.typists = {}
        unread.delete(id)
        stream_reset :messages
        join_room
        dispatch_event "chat:room-opened"
      end

      def load_earlier
        return unless oldest_id

        page = room_messages.where(id: ...oldest_id).order(id: :desc).limit(PAGE).to_a
        page.each { |message| stream_insert :messages, message, at: :start }
        self.oldest_id = page.last.id if page.any?
        dispatch_event "chat:earlier-loaded"
      end

      def send_message(params)
        message = room_messages.new(body: params[:draft], user_id: current_user.id, author_name: current_user.first_name)

        if message.save
          self.draft = ""
          self.error = nil
          self.last_typing_at = nil
          dispatch_event "chat:sent"
        else
          self.draft = params[:draft].to_s
          self.error = message.errors.full_messages.to_sentence
        end
      end

      def edit_message(params)
        message = own_message(params[:id]) or return
        previous = own_message(editing_id) if editing_id

        self.editing_id = message.id
        stream_update :messages, previous if previous
        stream_update :messages, message
        dispatch_event "chat:editing", id: dom_id(message, :messages)
      end

      def cancel_edit
        message = own_message(editing_id) if editing_id
        self.editing_id = nil
        stream_update :messages, message if message
      end

      def save_edit(params)
        message = own_message(params[:id]) or return

        if message.update(body: params[:body])
          self.editing_id = nil
        else
          stream_update :messages, message
        end
      end

      def delete_message(params)
        own_message(params[:id])&.destroy
      end

      private

      def room_messages = Message.where(room_id:)

      def own_message(id) = room_messages.find_by(id:, user_id: current_user.id)

      def viewer_id = subscribed? ? current_user.id : nil

      def join_room
        stream_from(Room.channel(room_id), coder: ActiveSupport::JSON) { |payload| receive(payload) }
      end

      def receive(payload)
        case payload["event"]
        when "created" then message_created(payload["id"])
        when "updated" then message_updated(payload["id"])
        when "deleted" then stream_delete :messages, "messages_message_#{payload['id']}"
        when "typing" then someone_typing(payload)
        end
      end

      def message_created(id)
        message = Message.find_by(id:) or return

        stream_insert :messages, message
        typists.delete(message.user_id) if typists.key?(message.user_id)
        dispatch_event "chat:message-received", mine: mine?(message)
      end

      def message_updated(id)
        message = Message.find_by(id:) or return

        stream_update :messages, message
      end

      def count_unread(payload)
        id = payload["room_id"]
        unread[id] = unread.fetch(id, 0) + 1 unless id == room_id
      end

      # live-reactive writes of the draft are the keystrokes, at most one
      # broadcast per TYPING_INTERVAL
      def announce_typing
        return if current_dispatch.value.blank? || last_typing_at&.after?(TYPING_INTERVAL.ago)

        self.last_typing_at = Time.current
        ActionCable.server.broadcast(Room.channel(room_id), { event: "typing", user_id: current_user.id, name: current_user.first_name })
      end

      def someone_typing(payload)
        return if payload["user_id"] == current_user.id

        typists[payload["user_id"]] = { "name" => payload["name"], "at" => Time.current }
        Concurrent::ScheduledTask.execute(TYPING_TIMEOUT) { expire_typists }
      end

      def expire_typists
        Rails.application.executor.wrap do
          live_update do
            stale = typists.keys.select { |id| typists[id]["at"] <= TYPING_TIMEOUT.ago }
            stale.each { |id| typists.delete(id) }
          end
        end
      rescue LiveCable::Error
        nil # disconnected
      end

      attr_accessor :last_typing_at
    end
  end
end
