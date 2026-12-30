FactoryBot.define do
  factory :challenge do
    # In blocks, so each challenge gets its own date, worked out from the (frozen) clock.
    date { Faker::Date.between(from: 2.years.ago, to: 1.year.ago) }
    time_allowed { 5 }

    trait(:in_the_future) do
      date { Faker::Date.between(from: 1.month.from_now, to: 1.year.from_now) }
    end

    trait(:eight_hour) { time_allowed { 8 } }
    trait(:published) { published { true } }

    trait(:with_goals) do
      after :create do |challenge|
        create :goal, :compulsory, points_value: 50, challenge: challenge
        create_list :goal, 5, challenge: challenge
      end
    end

    trait(:with_team) do
      after :create do |challenge|
        create :team, challenge: challenge
      end
    end

    factory :challenge_with_goals_and_team, traits: [:with_goals, :with_team]
  end
end
