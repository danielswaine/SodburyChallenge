module TeamsHelper

  # Returns the most accurate start time of a team.
  def start_time(team)
    team.start_time
  end

  # Returns the most accurate phone-in time for a team.
  def phone_in_time(team)
    has_phoned_in?(team) ? team.phone_in_time : team.expected_phone_in_time
  end

  # Returns the most accurate finish time of a team.
  def finish_time(team)
    has_finished?(team) ? team.finish_time : team.expected_finish_time
  end

  # Returns a string representing the current status of a team.
  def current_status(team)
    if team.dropped_out?
      "Dropped out"
    elsif has_finished? team
      "Finished"
    elsif has_phoned_in? team
      "Phoned in"
    elsif has_started? team
      "On course"
    else
      nil
    end
  end

  # Used to only open collapsible panel for current year's challenge
  def is_current_year(challenge)
    if challenge.date.year == Time.now.year
      " in"
    else
      nil
    end
  end

  # Returns true if a team has started on the course.
  def has_started?(team)
    !team.actual_start_time.to_s.empty?
  end

  # Returns true if a team has phoned in.
  def has_phoned_in?(team)
    !team.phone_in_time.to_s.empty?
  end

  # Returns true if a team has finished.
  def has_finished?(team)
    !team.finish_time.to_s.empty?
  end

  # Returns a string explaining why a team was disqualified.
  def reason_for_disqualification(team)
    if team.disqualified?
      if team.dropped_out?
        "Dropped out"
      elsif visited_compulsory_checkpoints?(team) == false # nil until the team has finished
        "Omitted compulsory"
      elsif finished_late? team
        "Finished late"
      elsif team.forgot_to_phone_in
        "Didn't phone in"
      else
        "Disqualified"  # Disqualified manually for another reason.
      end
    end
  end

  # Returns true if a team finished over 30 minutes late.
  def finished_late?(team)
    if has_finished? team
      team.minutes_late >= 30
    end
  end

  # Returns true if a team visited all compulsory checkpoints.
  def visited_compulsory_checkpoints?(team)
    if has_finished? team
      visited_all = true
      team.challenge.goals.each do |goal|
        visited_checkpoint = team.visited_numbers.include?(goal.checkpoint.number)
        visited_all &&= visited_checkpoint if goal.compulsory?
      end
      visited_all
    end
  end

  # Returns expected finish time + 30 minutes for public view
  def expected_finish_time_with_padding(team)
    team.expected_finish_time(extra: 30.minutes)
  end

end
