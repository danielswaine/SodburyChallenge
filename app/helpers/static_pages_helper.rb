module StaticPagesHelper
  # Return a unique list of groups associated with the teams of a challenge
  def group_list(teams)
    teams.map { |c| c.group.capitalize }
         .uniq
         .to_sentence(two_words_connector: ' & ', last_word_connector: ' & ')
  end

  # Returns the teams' results in order: highest score first, then least late,
  # then by name. Teams level on score and lateness share a position, marked "=",
  # and the next result takes the next number (1st=, 1st=, 2nd). Lateness is only
  # given where teams share a score, as that's when it decides the order.
  # Unscored teams go last, without a position.
  def results_table(teams)
    scored, unscored = teams.partition(&:score)

    rows = scored.map do |team|
      late = lateness_in_minutes(expected_finish_time(team), team.finish_time)
      { name: team.name, score: team.score, minutes_late: late }
    end
    # Negative score, so the highest comes first.
    rows.sort_by! { |row| [-row[:score], row[:minutes_late], row[:name]] }

    teams_on_score = rows.map { |row| row[:score] }.tally
    # Each group shares a position, so number the groups rather than the teams.
    tied_groups = rows.group_by { |row| [row[:score], row[:minutes_late]] }.values

    ranked = tied_groups.each.with_index(1).flat_map do |tied, position|
      label = tied.size > 1 ? "#{position.ordinalize}=" : position.ordinalize
      tied.map do |row|
        late = row[:minutes_late] if teams_on_score[row[:score]] > 1
        row.merge(position: label, minutes_late: late)
      end
    end

    ranked + unscored.sort_by(&:name).map do |team|
      { position: '–', name: team.name, score: nil, minutes_late: nil }
    end
  end

  def format_minutes_late(minutes)
    if minutes.nil?
      ''
    elsif minutes < 0
      "(finished #{pluralize(minutes.abs, 'minute')} early)"
    elsif minutes == 0
      '(finished exactly on time)'
    else
      "(finished #{pluralize(minutes, 'minute')} late)"
    end
  end
end
