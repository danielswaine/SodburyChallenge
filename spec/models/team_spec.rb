require 'rails_helper'

RSpec.describe Team, type: :model do
  subject { build_stubbed(:team) }
  let(:groups) do
    %i[scouts explorers non_competitive
       network leaders guides rangers]
  end

  describe 'associations' do
    it { is_expected.to belong_to(:challenge).inverse_of(:teams) }

    it do
      is_expected.to have_many(:members).inverse_of(:team).dependent(:destroy)
    end
  end

  describe 'validations' do
    context 'when given a new name' do
      it 'it tidies the format' do
        team = create(:team, name: 'a RandomTeam_name')
        team.valid?
        expect(team.name).to eq('A Random Team Name')
      end

      it { is_expected.to validate_presence_of(:name) }

      it do
        is_expected.to validate_length_of(:name)
          .is_at_least(5).with_short_message('is too short')
          .is_at_most(70).with_long_message('is too long')
      end

      context 'with characters outside printable ASCII' do
        let(:valid_names) do
          ["O'Brien's Team", 'Team 1 - Blue (A)', 'Mud & Glory!']
        end
        let(:invalid_names) do
          ['Café Crew', 'Team ☃ Snow', "Tab\tTeam", "New\nLine Team"]
        end

        it { is_expected.to allow_values(*valid_names).for(:name) }

        it 'should not allow invalid characters' do
          is_expected.not_to allow_values(*invalid_names)
            .for(:name)
            .with_message('contains invalid characters')
        end
      end
    end

    context 'when given visited checkpoints' do
      it 'tidies the given values' do
        team = create(:team, visited: '  1, 5,2,1  ,9 ,5')
        team.valid?
        expect(team.visited).to eq('1, 2, 5, 9')
      end

      VALID_VISITED_CHECKPOINTS = [
        '1, 2, 3, 4, 5',
        '1,2,3,4,5',
        '1 ,2,3 ,4,5'
      ].freeze

      NON_CSV_VISITED_CHECKPOINTS = [
        ',1 ,2,3 ,4,5',
        '1,2 ,3,4, 5,'
      ].freeze

      INVALID_CHARS_IN_VISITED_CHECKPOINTS = [
        '!,1,2,3, 4,5',
        '1,2,@,3,4,5',
        '1;,2,3,4,5'
      ].freeze

      it do
        is_expected.to allow_values(*VALID_VISITED_CHECKPOINTS).for(:visited)
      end

      it do
        is_expected.not_to allow_values(*NON_CSV_VISITED_CHECKPOINTS)
          .for(:visited)
          .with_message('checkpoints must be a comma-separated list')
      end

      it do
        is_expected.not_to allow_values(*INVALID_CHARS_IN_VISITED_CHECKPOINTS)
          .for(:visited)
          .with_message('checkpoints list contains invalid characters')
      end
    end

    it { is_expected.to validate_presence_of(:challenge_id) }

    context 'when given a new group' do
      it do
        is_expected.to define_enum_for(:group).with(groups)
      end

      it { is_expected.to validate_presence_of(:group) }
    end

    context 'when given a new time' do
      VALID_TIMES = [
        '00:00',
        '09:00',
        '10:00',
        '19:00',
        '20:00',
        '23:00',
        '10:00',
        '10:09',
        '10:50',
        '10:59'
      ].freeze

      INVALID_TIMES = [
        '24:00',
        '29:00',
        '31:00',
        '41:00',
        '51:00',
        '61:00',
        '71:00',
        '81:00',
        '91:00',
        '00:60',
        '00:70',
        '00:80',
        '00:90'
      ].freeze

      it { is_expected.to validate_presence_of(:planned_start_time) }

      %i[planned_start_time actual_start_time phone_in_time finish_time]
        .each do |time|
        it { is_expected.to allow_values(*VALID_TIMES).for(time) }

        it do
          is_expected.not_to allow_values(*INVALID_TIMES)
            .for(time)
            .with_message('must be a valid 24-hour time')
        end
      end
    end

    context 'when given a planned_start_time already used in same challenge' do
      it 'should not allow time to be used' do
        challenge = create(:challenge)
        create(:team, challenge: challenge, planned_start_time: '18:00')
        team = build_stubbed(:team, challenge: challenge, planned_start_time: '18:00')
        team.valid?
        expect(team.errors[:planned_start_time]).to eq(
          ['has already been taken']
        )
      end
    end

    context 'when given a planned_start_time already used in another challenge' do
      it 'should allow time to be used' do
        challenge = create(:challenge)
        challenge2 = create(:challenge)
        create(:team, challenge: challenge, planned_start_time: '18:00')
        team = build_stubbed(:team, challenge: challenge2, planned_start_time: '18:00')
        team.valid?
        expect(team.errors[:planned_start_time]).to eq([])
      end
    end

    context 'when given a new score' do
      it { is_expected.to allow_value('', nil).for(:score) }

      it do
        should validate_numericality_of(:score)
          .only_integer
          .with_message('must be an integer')
      end
    end
  end

  describe '#calculate_score' do
    let(:five_hour_challenge) { create(:challenge_with_goals_and_team) }
    let(:team) { five_hour_challenge.teams.first }
    let(:compulsory) do
      five_hour_challenge.goals.where(compulsory: true)
                         .map { |g| g.checkpoint.number }
                         .to_s.tr('[]', '') + ', '
    end
    let(:goals) do
      five_hour_challenge.goals.where(compulsory: false)
                         .map { |g| g.checkpoint.number }
                         .sample(3).to_s.tr('[]', '')
    end

    context 'when visited empty' do
      it 'should not calculate score' do
        team = create(:team, visited: nil)
        team.valid?
        expect(team.score).to eq(nil)
      end
    end

    context 'when visited not empty' do
      it 'should calculate score' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:00'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end
    end

    context 'when team does not visit compulsory' do
      it 'should disqualify team' do
        team.update(
          visited: goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:00'
        )
        team.valid?
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(90)
      end
    end

    BONUSES = %i[
      bonus_one bonus_two bonus_three bonus_four bonus_five
    ].freeze

    context 'when team gets bonus based on specific checkpoints' do
      BONUSES.each do |bonus|
        it "should add #{bonus} points to their score" do
          specific_checkpoint_bonus = "{ visit: [#{goals}], value: 50}"
          five_hour_challenge.update_attribute(bonus, specific_checkpoint_bonus)
          five_hour_challenge.valid?
          team.update(
            visited: compulsory + goals,
            actual_start_time: '18:00',
            phone_in_time: '20:30',
            finish_time: '23:00'
          )
          team.valid?
          expect(team.disqualified).to eq(false)
          expect(team.score).to eq(190)
        end
      end
    end

    context 'when team gets bonus based on total visited' do
      BONUSES.each do |bonus|
        it "should add #{bonus} points to their score" do
          total_visited_bonus = '{ visit: 2, value: 50}'
          five_hour_challenge.update_attribute(bonus, total_visited_bonus)
          five_hour_challenge.valid?
          team.update(
            visited: compulsory + goals,
            actual_start_time: '18:00',
            phone_in_time: '20:30',
            finish_time: '23:00'
          )
          team.valid?
          expect(team.disqualified).to eq(false)
          expect(team.score).to eq(190)
        end
      end
    end

    context 'when team does not phone in' do
      it 'should disqualify team' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          finish_time: '23:00',
          forgot_to_phone_in: true
        )
        team.valid?
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(110)
      end
    end

    context 'when team phones in late' do
      it 'should remove some of 30 point bonus (after planned phone in)' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:45',
          finish_time: '23:00'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(125)
      end
    end

    context 'when team phones in late' do
      it 'should remove some of 30 point bonus (before planned phone in)' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:15',
          finish_time: '23:00'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(125)
      end
    end

    context 'when team phones in on time' do
      it 'should give full 30 point bonus' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:00'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end
    end

    context 'when team returns late' do
      it 'should disqualify team' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:45'
        )
        team.valid?
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(110)
      end
    end

    context 'when team returns within 30 minute limit' do
      it 'should remove some of 30 point bonus' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:15'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(125)
      end
    end

    context 'when team returns on time' do
      it 'should give full 30 point bonus' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:00'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end
    end

    context 'when team returns early' do
      it 'should give full 30 point bonus' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '22:30'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end
    end

    context 'when team drops out' do
      it 'should disqualify team' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          dropped_out: true
        )
        team.valid?
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(110)
      end
    end

    context 'when times are >= 12 hours apart (lateness_in_minutes)' do
      it 'treats a return just after midnight as late, not early' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:50', # expected finish 23:50
          phone_in_time: '21:20',
          finish_time: '00:10'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(120)
      end

      it 'treats a return just before midnight as early, not late' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '19:10', # expected finish 00:10
          phone_in_time: '21:40',
          finish_time: '23:50'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end

      it 'disqualifies a return over 30 minutes late across midnight' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '18:50', # expected finish 23:50
          phone_in_time: '21:20',
          finish_time: '00:30'
        )
        team.valid?
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(110)
      end

      it 'handles a phone in either side of midnight' do
        team.update(
          visited: compulsory + goals,
          actual_start_time: '21:40', # expected phone in 00:10
          phone_in_time: '23:55',
          finish_time: '02:40'
        )
        team.valid?
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(125)
      end
    end

    # Scores a team that set off at 18:00 (so due to phone in at 20:30 and
    # finish at 23:00 in this 5-hour challenge). 30 to start + 50 compulsory +
    # 3 x 10 goals + 30 phone-in = 140 when on time with no bonuses.
    def score_team(visited:, phone_in: '20:30', finish: '23:00')
      team.update!(
        visited: visited, actual_start_time: '18:00',
        phone_in_time: phone_in, finish_time: finish
      )
    end

    context 'when a bonus is not earned' do
      it 'withholds a specific-checkpoints bonus if one of them was missed' do
        # The bonus needs all five ordinary checkpoints; the team visits three.
        all = five_hour_challenge.goals.where(compulsory: false).map { |g| g.checkpoint.number }
        five_hour_challenge.update_attribute(:bonus_one, "{ visit: [#{all.join(', ')}], value: 50}")
        score_team(visited: compulsory + goals)
        expect(team.score).to eq(140)
      end

      it 'withholds a total-visited bonus if the team is one short' do
        five_hour_challenge.update_attribute(:bonus_one, '{ visit: 5, value: 50}')
        score_team(visited: compulsory + goals) # 4 checkpoints
        expect(team.score).to eq(140)
      end
    end

    context 'when the team visits exactly the number a bonus needs' do
      it 'gives the bonus' do
        five_hour_challenge.update_attribute(:bonus_one, '{ visit: 4, value: 50}')
        score_team(visited: compulsory + goals) # 4 checkpoints
        expect(team.score).to eq(190)
      end
    end

    context 'when the team earns two bonuses' do
      it 'adds both' do
        five_hour_challenge.update_attribute(:bonus_one, '{ visit: 2, value: 50}')
        five_hour_challenge.update_attribute(:bonus_two, '{ visit: 3, value: 20}')
        score_team(visited: compulsory + goals)
        expect(team.score).to eq(210)
      end
    end

    context 'when the team returns 29 minutes late' do
      it 'takes off 29 points without disqualifying' do
        score_team(visited: compulsory + goals, finish: '23:29')
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(111)
      end
    end

    context 'when the team returns exactly 30 minutes late' do
      it 'disqualifies the team and takes off 30 points' do
        score_team(visited: compulsory + goals, finish: '23:30')
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(110)
      end
    end

    context 'when the team phones in more than 30 minutes out' do
      it 'gives no phone-in points rather than taking points off' do
        score_team(visited: compulsory + goals, phone_in: '21:15') # 45 minutes late
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(110)
      end
    end

    context 'with two compulsory checkpoints' do
      let!(:first_compulsory) { compulsory } # worked out before the second exists
      let!(:second_compulsory) do
        create(:goal, :compulsory, points_value: 50, challenge: five_hour_challenge).tap do
          five_hour_challenge.goals.reset
        end
      end

      it 'disqualifies a team that visits only one of them' do
        score_team(visited: first_compulsory + goals)
        expect(team.disqualified).to eq(true)
      end

      it 'does not disqualify a team that visits both' do
        score_team(visited: "#{first_compulsory}#{second_compulsory.checkpoint.number}, #{goals}")
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(190)
      end
    end

    context 'when visited is cleared after scoring' do
      it 'clears the score',
         skip: 'Bug: the score is only worked out when visited is present, so the old score stays' do
        score_team(visited: compulsory + goals)
        team.update!(visited: '')
        expect(team.reload.score).to be_nil
      end
    end
  end
end
