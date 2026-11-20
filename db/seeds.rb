Challenge.destroy_all
Checkpoint.destroy_all
User.destroy_all
Goal.destroy_all
Member.destroy_all
Message.destroy_all
Team.destroy_all

User.create(
  name: 'Test User',
  email: 'test@test.com',
  password: 'testingtesting123',
  password_confirmation: 'testingtesting123',
  admin: false
)

User.create(
  name: 'Admin User',
  email: 'admin@admin.com',
  password: 'adminadmin123',
  password_confirmation: 'adminadmin123',
  admin: true
)

p "#{User.count} Users created."

50.times do |num|
  description = Faker::Lorem.sentence
  Checkpoint.create(
    number: num + 1,
    grid_reference: format('%04d-%04d', (5 * rand(2000)), (5 * rand(2000))),
    description: description
  )
end

p "#{Checkpoint.count} Checkpoints created."

4.times do
  date = Faker::Date.between(2.years.ago, 1.year.from_now)
  Challenge.create(date: date, time_allowed: 5)
  Challenge.create(date: date, time_allowed: 8)
end

p "#{Challenge.count} Challenges created."

# Use the real ids: they keep counting up after destroy_all, so they aren't
# 1-50 after the first run.
checkpoints = Checkpoint.all.to_a

Challenge.all.each do |ch|
  checkpoints.sample(15).each do |checkpoint|
    Goal.create(
      challenge: ch,
      checkpoint: checkpoint,
      points_value: rand(50),
      compulsory: false,
      start_point: false
    )
  end
end

p "#{Goal.count} Goals created."

# Battery voltage ranges (in tenths of a volt) for each battery level the
# tracker sends: Good, Low and Dead. The tracker runs on two alkaline AA cells
# in series: about 1.6V each when new, ~1.1V each when low and ~1.0V or less
# each when spent.
BATTERY_TENTHS = { 'G' => 26..32, 'L' => 22..25, 'D' => 18..21 }.freeze

Challenge.all.each_with_index do |ch, _idx|
  challenge = ch.date
  day = challenge.day.to_i
  month = challenge.month.to_i
  year = challenge.year.to_i

  # 20 different start times (5-minute slots from 17:00 to 23:55), so none
  # fail the one-team-per-start-time rule.
  start_times = (17..23).flat_map { |h| (0..55).step(5).map { |m| format('%d:%02d', h, m) } }
                        .sample(20).sort

  20.times do |num|
    Team.create(
      challenge_id: ch.id,
      group: %i[scouts explorers non_competitive network leaders].sample,
      name: "Team #{num + 1}",
      planned_start_time: start_times[num]
    )

    5.times do
      # A voltage that matches the battery level (tenths of a volt, as sent).
      battery_level = %w[G L D].sample
      battery_voltage = (BATTERY_TENTHS.fetch(battery_level).to_a.sample / 10.0).to_s

      Message.create(
        team_number: num + 1,
        # Any time on the day of the challenge or the day after.
        gps_fix_timestamp: Faker::Time.between(challenge, challenge + 1.day),
        latitude: rand(51.537422..51.641655).round(5).to_s,
        longitude: rand(-2.516653..-2.34929).round(5).to_s,
        speed: rand(10),
        battery_level: battery_level,
        battery_voltage: battery_voltage,
        # 0-31 is the modem's signal range; 99 means no signal could be detected.
        rssi: rand(10).zero? ? 99 : rand(0..31),
        mobile_number: '+447123456789'
      )
    end
  end
end

p "#{Team.count} Teams created."
p "#{Message.count} Messages created"

Team.first(25).each do |team|
  5.times do
    Member.create(
      name: Faker::Name.name,
      team: team
    )
  end
end

p "#{Member.count} Members created."
