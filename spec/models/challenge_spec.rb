require 'rails_helper'

RSpec.describe Challenge, type: :model do
  describe 'database rules' do
    it { is_expected.to have_db_column(:published).with_options(null: false) }
  end

  describe 'associations' do
    it { is_expected.to have_many(:goals).dependent(:destroy) }

    it { is_expected.to have_many(:checkpoints).through(:goals) }

    it do
      is_expected.to have_many(:teams)
        .inverse_of(:challenge)
        .dependent(:destroy)
    end
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:date) }

    context 'when given a new time allowed value' do
      it { is_expected.to validate_presence_of(:time_allowed) }

      it do
        is_expected.to validate_inclusion_of(:time_allowed)
          .in_array([5, 8])
          .with_message('must be 5 or 8 hours')
      end
    end

    # Valid bonus formats.
    valid_bonus_formats = [
      # Based on total checkpoints.
      '{ visit: 1, value: 1 }',
      '{ visit: 10, value: 50 }',
      '{ visit: 999, value: 99 }',
      # Based on visiting a specific subset of checkpoints.
      '{ visit: [1], value: 1 }',
      '{ visit: [1, 99], value: 50 }',
      '{ visit: [1, 99, 999], value: 99 }'
    ].freeze

    # Invalid total checkpoints visited bonus format.
    invalid_bonus_formats = [
      # Based on total checkpoints.
      '{ visit: 0, value: 1 }',
      '{ visit: 01, value: 10 }',
      '{ visit: 001, value: 200 }',
      '{ visit: 1, value: 0 }',
      '{ visit: 10, value: 01 }',
      '{ visit: 100, value: 001 }',
      # Based on visiting a specific subset of checkpoints.
      '{ visit: [0, 1, 10], value: 1}',
      '{ visit: [1, 01, 10], value: 50}',
      '{ visit: [1, 10, 001], value: 900}',
      '{ visit: [1, 50, 99], value: 0}',
      '{ visit: [1, 50, 99], value: 01}',
      '{ visit: [1, 50, 99], value: 001}'
    ].freeze

    # Invalid characters in bonus string.
    invalid_bonus_character_formats = [
      # Based on total checkpoints.
      '{ visit: 1-, value: 1 }',
      '{ visit: 10, value: 50! }',
      '{ visit: 99;9, value: 99 }',
      # Based on visiting a specific subset of checkpoints.
      '{ visit: [1@], value: 1 }',
      '{ visit: [1, 99], value: (50 }',
      '{ visit: [1, 99, 999"], value: 99 }'
    ].freeze

    bonus_attributes = %i[bonus_one bonus_two bonus_three
                          bonus_four bonus_five].freeze
    test_bonus_string = '{ visit: [1, 99, 999], value: 99 }'.freeze

    context 'when given a new bonus' do
      bonus_attributes.each do |bonus|
        it { is_expected.to allow_values(*valid_bonus_formats).for(bonus) }

        it do
          is_expected.not_to allow_values(*invalid_bonus_formats)
            .for(bonus)
            .with_message('does not have a valid format')
        end

        it do
          is_expected.not_to allow_values(*invalid_bonus_character_formats)
            .for(bonus)
            .with_message('contains invalid characters')
        end

        it 'prettifies the bonus string' do
          challenge = create(:challenge)
          challenge.update_attribute(bonus, test_bonus_string)
          challenge.valid?
          expect(challenge[bonus]).to eq(test_bonus_string)
        end
      end
    end
  end

  describe '#visits_by_checkpoint' do
    it 'counts the teams that visited each checkpoint, in number order' do
      challenge = create(:challenge)
      [30, 10, 20].each do |number|
        create(:goal, challenge: challenge, checkpoint: create(:checkpoint, number: number))
      end
      create(:team, challenge: challenge, visited: '10, 20')
      create(:team, challenge: challenge, visited: '20')
      create(:team, challenge: challenge, visited: '0')
      create(:team, challenge: challenge)
      expect(challenge.visits_by_checkpoint.to_a).to eq([[10, 1], [20, 2], [30, 0]])
    end
  end

  describe '.goals_by_checkpoint' do
    it 'groups the goals of every challenge on the date by checkpoint' do
      date = Date.today
      other_day = create(:challenge, date: date - 1.day)
      create(:goal, challenge: other_day)

      five_hour = create(:challenge, date: date)
      shared_goal_five_hour = create(:goal, challenge: five_hour)
      eight_hour = create(:challenge, :eight_hour, date: date)
      eight_hour_only_goal = create(:goal, challenge: eight_hour)
      shared_goal_eight_hour = create(
        :goal, challenge: eight_hour, checkpoint_id: shared_goal_five_hour.checkpoint_id
      )

      expect(Challenge.goals_by_checkpoint(date)).to eq(
        [
          [shared_goal_five_hour.checkpoint_id, [shared_goal_five_hour, shared_goal_eight_hour]],
          [eight_hour_only_goal.checkpoint_id, [eight_hour_only_goal]]
        ]
      )
    end

    it 'lists the 5-hour goal first when the 8-hour challenge was created first' do
      checkpoint = create(:checkpoint)
      eight_hour_goal = create(:goal, checkpoint: checkpoint, challenge: create(:challenge, :eight_hour, date: Date.today))
      five_hour_goal = create(:goal, checkpoint: checkpoint, challenge: create(:challenge, date: Date.today))

      expect(Challenge.goals_by_checkpoint(Date.today)).to eq([[checkpoint.id, [five_hour_goal, eight_hour_goal]]])
    end
  end

  describe '.find_goals_from_same_challenge_date' do
    context 'with a goal from one challenge' do
      it 'includes the goal data' do
        challenge = create(:challenge)
        goal = create(:goal, challenge: challenge)
        expect(Challenge.find_goals_from_same_challenge_date(challenge.date)).to eq(
          [
            {
              number: goal.checkpoint.number,
              grid_reference: goal.checkpoint.grid_reference,
              description: goal.checkpoint.description,
              points_value: [{
                time_allowed: goal.challenge.time_allowed,
                points_value: goal.points_value,
                start: goal.start_point,
                compulsory: goal.compulsory
              }]
            }
          ]
        )
      end
    end

    context 'with the same goal on different challenge dates' do
      it 'includes the goal data from one challenge' do
        challenge = create(:challenge, date: Date.today)
        challenge1 = create(:challenge, date: Date.today - 1.day)
        goal = create(:goal, challenge: challenge)
        create(:goal, challenge: challenge1)
        expect(Challenge.find_goals_from_same_challenge_date(challenge.date)).to eq(
          [
            {
              number: goal.checkpoint.number,
              grid_reference: goal.checkpoint.grid_reference,
              description: goal.checkpoint.description,
              points_value: [{
                time_allowed: goal.challenge.time_allowed,
                points_value: goal.points_value,
                start: goal.start_point,
                compulsory: goal.compulsory
              }]
            }
          ]
        )
      end
    end

    context 'with the same goal in multiple challenges' do
      it 'formats all goals' do
        checkpoint = create(:checkpoint)
        challenge = create(:challenge, date: Date.today)
        challenge2 = create(:challenge, :eight_hour, date: Date.today)
        goal  = create(:goal, checkpoint: checkpoint, challenge: challenge)
        goal2 = create(:goal, checkpoint: checkpoint, challenge: challenge2, points_value: 20)
        expect(Challenge.find_goals_from_same_challenge_date(challenge.date)).to eq(
          [
            {
              number: goal.checkpoint.number,
              grid_reference: goal.checkpoint.grid_reference,
              description: goal.checkpoint.description,
              points_value: [
                {
                  time_allowed: goal.challenge.time_allowed,
                  points_value: goal.points_value,
                  start: goal.start_point,
                  compulsory: goal.compulsory
                },
                {
                  time_allowed: goal2.challenge.time_allowed,
                  points_value: goal2.points_value,
                  start: goal2.start_point,
                  compulsory: goal2.compulsory
                }
              ]
            }
          ]
        )
      end
    end

    context 'when the 8-hour challenge was created first' do
      it 'lists the 5-hour points first' do
        checkpoint = create(:checkpoint)
        create(:goal, checkpoint: checkpoint, challenge: create(:challenge, :eight_hour, date: Date.today))
        create(:goal, checkpoint: checkpoint, challenge: create(:challenge, date: Date.today))

        goals = Challenge.find_goals_from_same_challenge_date(Date.today)
        expect(goals.first[:points_value].map { |points| points[:time_allowed] }).to eq([5, 8])
      end
    end

    context 'with a start goal' do
      it 'formats data as start' do
        challenge = create(:challenge)
        goal = create(:goal, :start_point, challenge: challenge)
        expect(Challenge.find_goals_from_same_challenge_date(challenge.date)).to eq(
          [
            {
              number: goal.checkpoint.number,
              grid_reference: goal.checkpoint.grid_reference,
              description: goal.checkpoint.description,
              points_value: [{
                time_allowed: goal.challenge.time_allowed,
                points_value: goal.points_value,
                start: goal.start_point,
                compulsory: goal.compulsory
              }]
            }
          ]
        )
      end
    end

    context 'with a compulsory goal' do
      it 'formats data as compulsory' do
        challenge = create(:challenge)
        goal = create(:goal, :compulsory, challenge: challenge)
        expect(Challenge.find_goals_from_same_challenge_date(challenge.date)).to eq(
          [
            {
              number: goal.checkpoint.number,
              grid_reference: goal.checkpoint.grid_reference,
              description: goal.checkpoint.description,
              points_value: [{
                time_allowed: goal.challenge.time_allowed,
                points_value: goal.points_value,
                start: goal.start_point,
                compulsory: goal.compulsory
              }]
            }
          ]
        )
      end
    end
  end

  describe '#bonuses' do
    it 'returns the five bonuses in order, with nil for any not set' do
      challenge = build_stubbed(
        :challenge, bonus_one: '{ visit: [1, 20], value: 15 }', bonus_two: '', bonus_four: '{ visit: 8, value: 50 }'
      )
      expect(challenge.bonuses).to eq([{ visit: [1, 20], value: 15 }, nil, nil, { visit: 8, value: 50 }, nil])
    end

    it 'returns five nils when none are set' do
      expect(build_stubbed(:challenge).bonuses).to eq([nil] * 5)
    end

    it 'refuses anything that is not a bonus' do
      challenge = build_stubbed(:challenge, bonus_one: 'puts("this was run")')
      expect { challenge.bonuses }.to raise_error(ArgumentError, /Can't read bonus/)
    end

    it 'refuses an empty list of checkpoints, which every team would earn' do
      challenge = build_stubbed(:challenge, bonus_one: '{ visit: [,], value: 50 }')
      expect { challenge.bonuses }.to raise_error(ArgumentError, /Can't read bonus/)
    end
  end
end
