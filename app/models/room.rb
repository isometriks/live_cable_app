class Room < ApplicationRecord
  ACTIVITY_CHANNEL = "chat_rooms"

  has_many :messages, dependent: :delete_all

  validates :name, presence: true, uniqueness: true

  def self.channel(id) = "chat_room_#{id}"
end
