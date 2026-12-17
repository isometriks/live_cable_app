# Demo users aren't saved (see ApplicationCable::Connection), so a message
# keeps its author's id and name rather than a users row to join.
class Message < ApplicationRecord
  MAX_LENGTH = 500

  belongs_to :room

  normalizes :body, with: ->(body) { body.strip }

  validates :body, presence: true, length: { maximum: MAX_LENGTH }
  validates :user_id, :author_name, presence: true

  after_create_commit do
    broadcast_event("created")
    ActionCable.server.broadcast(Room::ACTIVITY_CHANNEL, { room_id: })
  end
  after_update_commit { broadcast_event("updated") }
  after_destroy_commit { broadcast_event("deleted") }

  def edited? = updated_at > created_at

  private

  def broadcast_event(event)
    ActionCable.server.broadcast(Room.channel(room_id), { event:, id: })
  end
end
