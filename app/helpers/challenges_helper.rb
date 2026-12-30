module ChallengesHelper

  def points_available(challenge)

    start_with = 30
    phone_in_bonus = 30

    from_goals = challenge.goals.reduce(0) do |tally, goal|
      tally + goal.points_value
    end

    from_bonuses = challenge.bonuses.reduce(0) do |tally, bonus|
      tally + (bonus ? bonus[:value] : 0)
    end

    start_with + phone_in_bonus + from_goals + from_bonuses
  end

end
