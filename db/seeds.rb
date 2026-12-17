# Sample contacts for the Team Builder example
%w[engineer designer].each do |role|
  3.times do
    Contact.find_or_create_by!(
      name: Faker::Name.first_name,
      role: role
    )
  end
end

puts "Seeded #{Contact.count} contacts"

# Rooms for the Chat Rooms example; General has more than one page of history
authors = { 1 => "Ann", 2 => "Ben", 3 => "Chloe", 4 => "Dev" }
Faker::Config.random = Random.new(7)

{ "General" => 120, "Random" => 12, "Help" => 5 }.each do |name, count|
  room = Room.find_or_create_by!(name:)
  next if room.messages.exists?

  start = count.minutes.ago
  count.times do |i|
    user_id, author_name = authors.to_a.sample(random: Faker::Config.random)
    at = start + i.minutes
    room.messages.insert!({ user_id:, author_name:, body: Faker::Hacker.say_something_smart, created_at: at, updated_at: at })
  end
end

puts "Seeded #{Room.count} rooms with #{Message.count} messages"
