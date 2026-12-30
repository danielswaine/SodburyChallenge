# Sample data for development and testing. Deletes everything first, so it
# must never run against production.
abort 'db/seeds.rb deletes all data, so it will not run in production.' if Rails.env.production?

# Tracker battery voltage (in tenths of a volt) for each level it sends: Good,
# Low and Dead.
battery_tenths = { 'G' => 26..32, 'L' => 22..25, 'D' => 18..21 }.freeze

# The area around Chipping Sodbury, as 10 m grid references (e.g. 7275-8265)
# and as latitude/longitude for tracker messages.
eastings = (6800..7900).step(5).to_a
northings = (7800..8900).step(5).to_a
latitudes = 51.537422..51.641655
longitudes = -2.516653..-2.34929

# Every 5-minute start slot from 17:00 to 23:55.
start_slots = (17..23).flat_map { |h| (0..55).step(5).map { |m| format('%02d:%02d', h, m) } }

# Made-up team names for each group, e.g. "3rd Lake Imogeneborough Scouts" or
team_name = lambda do |group|
  group_number = rand(1..15).ordinalize
  place = Faker::Address.city
  case group
  when 'explorers' then "#{Faker::Team.creature.singularize.titleize} Explorers"
  when 'guides' then "#{group_number} #{place} Guides"
  when 'rangers' then "#{group_number} #{place} Rangers"
  when 'network' then "#{place} Scout Network"
  when 'leaders' then "#{place} Leaders"
  else "#{group_number} #{place} Scouts" # scouts and non-competitive
  end
end

# Mostly scouts, some explorers, a few guides and rangers, and the odd
# network, leaders or non-competitive team.
group_weights = { 'scouts' => 12, 'explorers' => 10, 'guides' => 2, 'rangers' => 2,
                  'network' => 1, 'leaders' => 1, 'non_competitive' => 1 }
weighted_groups = group_weights.flat_map { |group, weight| [group] * weight }

# 20 teams for a challenge, all with different names. About 1 group in 6
# enters two teams, e.g. "1st Lake Imogeneborough Scouts A" and "... B".
# Explorers only enter the 8-hour challenge.
challenge_teams = lambda do |hours|
  groups = hours == 8 ? weighted_groups : weighted_groups - ['explorers']
  teams = []
  used_names = []
  while teams.size < 20
    group = groups.sample
    # Try a few names; if they're all taken, pick a different group instead.
    name = Array.new(20) { team_name.call(group) }.find { |n| !used_names.include?(n) }
    next unless name

    used_names << name
    if teams.size <= 18 && rand(6).zero?
      teams << [group, "#{name} A"] << [group, "#{name} B"]
    else
      teams << [group, name]
    end
  end
  teams.shuffle
end

ActiveRecord::Base.transaction do
  # Children first, as there are no foreign keys to cascade.
  [Member, Message, Goal, Team, Challenge, Checkpoint, User].each(&:delete_all)

  User.create!(
    name: 'Test User', email: 'test@test.com', admin: false,
    password: 'testingtesting123', password_confirmation: 'testingtesting123'
  )
  User.create!(
    name: 'Admin User', email: 'admin@admin.com', admin: true,
    password: 'adminadmin123', password_confirmation: 'adminadmin123'
  )

  checkpoints = (1..50).map do |number|
    Checkpoint.create!(
      number: number,
      grid_reference: "#{eastings.sample}-#{northings.sample}",
      description: Faker::Lorem.sentence
    )
  end

  # One challenge day a year (two years ago to next year), each with a 5-hour
  # and an 8-hour challenge.
  (-2..1).each do |years_from_now|
    date = Faker::Date.between(
      from: Date.new(Date.current.year + years_from_now, 5, 1),
      to: Date.new(Date.current.year + years_from_now, 9, 30)
    )

    # Team numbers run on across the day's challenges (1-20, 21-40), as the map
    # tracks messages by team number for the whole day.
    last_team_number = 0

    Challenge::TIME_ALLOWED_OPTIONS.each do |hours|
      challenge = Challenge.create!(date: date, time_allowed: hours)

      # A start point, a compulsory checkpoint and 13 ordinary ones.
      start, compulsory, *others = checkpoints.sample(15)
      challenge.goals.create!(checkpoint: start, points_value: 0, start_point: true, compulsory: false)
      challenge.goals.create!(checkpoint: compulsory, points_value: 50, start_point: false, compulsory: true)
      others.each do |checkpoint|
        challenge.goals.create!(
          checkpoint: checkpoint, points_value: (2..10).to_a.sample * 5,
          start_point: false, compulsory: false
        )
      end

      start_slots.sample(20).sort.zip(challenge_teams.call(hours)).each do |start_time, (group, name)|
        number = (last_team_number += 1)

        # Logged times: setting off up to 10 minutes late and phoning in around
        # half way. Most teams finish on time or up to 30 minutes early; about
        # 1 in 10 is up to 29 minutes late (losing points) and 1 in 20 is 30-60
        # minutes late (disqualified).
        set_off = Time.zone.parse("#{date} #{start_time}") + rand(0..10) * 60
        phone_in = set_off + (hours * 30 + rand(-15..15)) * 60
        minutes_late = case rand(20)
                       when 0 then rand(30..60)
                       when 1, 2 then rand(1..29)
                       else rand(-30..0)
                       end
        finish = set_off + (hours * 60 + minutes_late) * 60

        # Checkpoints visited: 3 to all 13 of the ordinary ones, and the
        # compulsory one by 9 teams in 10 (the rest are disqualified).
        visited = others.sample(rand(3..others.size)).map(&:number)
        visited << compulsory.number unless rand(10).zero?

        team = challenge.teams.create!(
          name: name,
          group: group,
          planned_start_time: start_time,
          actual_start_time: set_off.strftime('%H:%M'),
          phone_in_time: phone_in.strftime('%H:%M'),
          finish_time: finish.strftime('%H:%M'),
          visited: visited.join(', ')
        )
        rand(2..5).times { team.members.create!(name: Faker::Name.name) }

        # 15 tracker messages while the team is out (which can run past
        # midnight into the next day), in time order.
        Array.new(15) { set_off + rand(hours * 3600) }.sort.each do |timestamp|
          battery_level = battery_tenths.keys.sample
          Message.create!(
            team_number: number,
            gps_fix_timestamp: timestamp,
            latitude: rand(latitudes).round(5).to_s,
            longitude: rand(longitudes).round(5).to_s,
            speed: rand(0.0..6.0).round(1).to_s, # walking pace, in km/h
            battery_level: battery_level,
            battery_voltage: (battery_tenths.fetch(battery_level).to_a.sample / 10.0).to_s,
            # 0-31 is the modem's signal range; 99 means no signal could be detected.
            rssi: rand(10).zero? ? 99 : rand(0..31),
            # Ofcom's range for drama/testing (07700 900000-900999).
            mobile_number: format('+447700900%03d', number)
          )
        end
      end
    end
  end
end

[User, Checkpoint, Challenge, Goal, Team, Member, Message].each do |model|
  puts "#{model.count} #{model.name.pluralize} created."
end
