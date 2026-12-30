class Team < ApplicationRecord
  belongs_to :challenge, inverse_of: :teams
  has_many :members, inverse_of: :team, dependent: :destroy
  enum :group, [:scouts, :explorers, :non_competitive,
                :network, :leaders, :guides, :rangers]

  scope :on_date, ->(date) { joins(:challenge).where(challenges: { date: date }) }

  scope :scouts_and_guides, -> { where(group: groups.values_at('scouts', 'guides')) }
  scope :explorers_and_rangers, -> { where(group: groups.values_at('explorers', 'rangers')) }
  scope :network_and_leaders, -> { where(group: groups.values_at('network', 'leaders')) }

  before_save do
    self.name = name.titleize

    if visited && visited.strip != '0'
      self.visited = visited_numbers.uniq.sort.join(', ')
    end

    # Start from the scorer's choice. calculate_score then disqualifies the team if
    # it finds a reason, such as finishing late.
    self.disqualified = manually_disqualified?

    if visited.present? && ready_to_score?
      self.score = calculate_score
    elsif visited.present? || visited_in_database.present?
      self.score = nil # its times or checkpoints have been removed
    end
  end

  validates :name, presence: true
  validates(
    :name,
    length: {
      in: 5..70,
      too_short: 'is too short',
      too_long: 'is too long'
    },
    format: {
      with: /\A[ -~]*\z/,
      message: 'contains invalid characters'
    },
    if: -> { name.present? }
  )

  validates :group, presence: true,
                    inclusion: { in: Team.groups.keys }

  validates :planned_start_time, presence: true, uniqueness: {
    scope: %i[challenge_id planned_start_time]
  }

  validates_each :planned_start_time, :actual_start_time,
                 :phone_in_time, :finish_time do |record, attr, value|
    unless value.to_s.empty?
      unless value =~ /\A(0[0-9]|1[0-9]|2[0-3]):[0-5][0-9]\z/
        record.errors.add(attr, 'must be a valid 24-hour time')
      end
    end
  end

  validates :score, allow_blank: true, numericality: {
    only_integer: true,
    message: 'must be an integer'
  }

  validates_each :visited do |record, attr, value|
    unless value.to_s.empty?
      if value.strip == '0'
        # The team didn't visit any checkpoints. (Blank means not scored yet.)
      elsif value =~ /\A *([1-9][0-9]* *, *)*[1-9][0-9]* *\z/
        # Valid checkpoint list.
      elsif value =~ /[^0-9, ]/
        record.errors.add(attr, 'checkpoints list contains invalid characters')
      elsif value.split(',').any? { |number| number.strip == '0' }
        record.errors.add(attr, "checkpoints can only include 0 on its own, for a team that didn't visit any")
      else
        record.errors.add(attr, 'checkpoints must be a comma-separated list')
      end
    end
  end

  # Only checked when the list changes, so that a team's other details can still
  # be edited if an old list has a number that isn't a goal.
  validate :visited_checkpoints_are_goals, if: :visited_changed?

  # The numbers of the checkpoints the team visited, leaving out the 0 that
  # means it didn't visit any.
  def visited_numbers
    visited.to_s.split(',').map(&:to_i).reject(&:zero?)
  end

  # The actual start time, or the planned one if the team hasn't started.
  def start_time
    actual_start_time.presence || planned_start_time
  end

  def expected_phone_in_time
    time_after_start(challenge.time_allowed * 1800)
  end

  def expected_finish_time(extra: 0)
    time_after_start(challenge.time_allowed * 3600 + extra)
  end

  # How late the team finished. Negative if it was early.
  def minutes_late
    lateness_in_minutes(expected_finish_time, finish_time)
  end

  private

  # A blank time would count as 00:00 and give the wrong score.
  def ready_to_score?
    actual_start_time.present? &&
      (phone_in_time.present? || forgot_to_phone_in?) &&
      (finish_time.present? || dropped_out?)
  end

  def visited_checkpoints_are_goals
    return if challenge.nil? || errors[:visited].any?

    unknown = visited_numbers.uniq - challenge.goals.map { |goal| goal.checkpoint.number }
    errors.add(:visited, "checkpoints not in this challenge: #{unknown.join(', ')}") if unknown.any?
  end

  def calculate_score
    total_points = 30 # All teams start with 30 points.

    # Points from visiting checkpoints
    challenge.goals.each do |goal|
      if goal.compulsory?
        disqualify unless visited? goal.checkpoint.number
      end
      total_points += goal.points_value if visited? goal.checkpoint.number
    end

    # Points from achieving checkpoint bonuses
    challenge.bonuses.each do |bonus|
      succeeded = false
      if bonus && bonus[:visit].is_a?(Array) # Bonus based on specific checkpoints.
        succeeded = bonus[:visit].reduce(true) do |memo, checkpoint_number|
          memo && visited?(checkpoint_number)
        end
      elsif bonus # Bonus based on total number of checkpoints.
        succeeded = (visited_numbers.uniq.size >= bonus[:visit])
      end
      total_points += succeeded ? bonus[:value] : 0
    end

    # Phone in bonus
    if forgot_to_phone_in?
      disqualify
    else
      minutes_away = lateness_in_minutes(expected_phone_in_time, phone_in_time).abs
      total_points += [30 - minutes_away, 0].max
    end

    # Late return penalty
    if dropped_out?
      disqualify
      total_points -= 30
    else
      disqualify if minutes_late >= 30
      total_points -= [minutes_late, 30].min if minutes_late > 0
    end

    total_points
  end

  def visited?(checkpoint_number)
    visited_numbers.include? checkpoint_number
  end

  def disqualify
    self.disqualified = true
  end

  def time_after_start(seconds)
    (Time.parse("#{challenge.date}T#{start_time}") + seconds).strftime('%R')
  end

  # The minutes since 00:00 of a 24-hour time.
  def time_to_i(time)
    hours, minutes = time.to_s.split(':').map(&:to_i)
    60 * hours.to_i + minutes.to_i
  end

  # The minutes between two 24-hour times, assuming they're within 12 hours of
  # each other.
  def lateness_in_minutes(intended_time, actual_time)
    lateness = time_to_i(actual_time) - time_to_i(intended_time)
    if lateness > 720
      lateness -= 1440
    elsif lateness < -720
      lateness += 1440
    end
    lateness
  end
end
