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

  describe 'database rules' do
    it { is_expected.to have_db_column(:disqualified).with_options(null: false) }
    it { is_expected.to have_db_column(:dropped_out).with_options(null: false) }
    it { is_expected.to have_db_column(:forgot_to_phone_in).with_options(null: false) }
  end

  describe 'validations' do
    context 'when given a new name' do
      it 'tidies the format' do
        team = create(:team, name: 'a RandomTeam_name')
        team.valid?
        expect(team.name).to eq('A Random Team Name')
      end

      it { is_expected.to validate_presence_of(:name) }
      it { is_expected.to gracefully_handle_blank(:name) }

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

        it 'does not allow invalid characters' do
          is_expected.not_to allow_values(*invalid_names)
            .for(:name)
            .with_message('contains invalid characters')
        end
      end
    end

    context 'when given visited checkpoints' do
      subject { build_stubbed(:team, challenge: challenge) }

      let(:challenge) { create(:challenge) }

      before do
        [1, 2, 3, 4, 5, 9].each do |number|
          create(:goal, challenge: challenge, checkpoint: create(:checkpoint, number: number))
        end
      end

      it 'tidies the given values' do
        team = create(:team, challenge: challenge, visited: '  1, 5,2,1  ,9 ,5')
        team.valid?
        expect(team.visited).to eq('1, 2, 5, 9')
      end

      valid_visited_checkpoints = [
        '1, 2, 3, 4, 5',
        '1,2,3,4,5',
        '1 ,2,3 ,4,5'
      ].freeze

      non_csv_visited_checkpoints = [
        ',1 ,2,3 ,4,5',
        '1,2 ,3,4, 5,'
      ].freeze

      invalid_chars_in_visited_checkpoints = [
        '!,1,2,3, 4,5',
        '1,2,@,3,4,5',
        '1;,2,3,4,5'
      ].freeze

      it do
        is_expected.to allow_values(*valid_visited_checkpoints).for(:visited)
      end

      it "does not allow checkpoints that aren't goals in the challenge" do
        is_expected.not_to allow_value('1, 54, 2, 99')
          .for(:visited)
          .with_message('checkpoints not in this challenge: 54, 99')
      end

      it "does not allow another challenge's checkpoints" do
        other = create(:goal, checkpoint: create(:checkpoint, number: 60))
        is_expected.not_to allow_value(other.checkpoint.number.to_s)
          .for(:visited)
          .with_message('checkpoints not in this challenge: 60')
      end

      it "still allows other details to be saved when an old list has one that isn't a goal" do
        team = create(:team, challenge: challenge)
        team.update_column(:visited, '1, 999')
        expect(Team.find(team.id).update(name: 'Renamed Team')).to eq(true)
      end

      it 'does not allow 0 with other checkpoints' do
        is_expected.not_to allow_values('0, 5', '5, 0')
          .for(:visited)
          .with_message("checkpoints can only include 0 on its own, for a team that didn't visit any")
      end

      it do
        is_expected.not_to allow_values(*non_csv_visited_checkpoints)
          .for(:visited)
          .with_message('checkpoints must be a comma-separated list')
      end

      it do
        is_expected.not_to allow_values(*invalid_chars_in_visited_checkpoints)
          .for(:visited)
          .with_message('checkpoints list contains invalid characters')
      end
    end

    context 'when given a new group' do
      it do
        is_expected.to define_enum_for(:group).with_values(groups)
      end

      it { is_expected.to validate_presence_of(:group) }
    end

    context 'when given a new time' do
      valid_times = [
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

      invalid_times = [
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
        it { is_expected.to allow_values(*valid_times).for(time) }

        it do
          is_expected.not_to allow_values(*invalid_times)
            .for(time)
            .with_message('must be a valid 24-hour time')
        end
      end
    end

    context 'when given a planned_start_time already used in same challenge' do
      it 'does not allow time to be used' do
        challenge = create(:challenge)
        create(:team, challenge: challenge, planned_start_time: '18:00')
        team = build(:team, challenge: challenge, planned_start_time: '18:00')
        team.valid?
        expect(team.errors[:planned_start_time]).to eq(
          ['has already been taken']
        )
      end

      it 'does not allow an existing team to change to that time' do
        challenge = create(:challenge)
        create(:team, challenge: challenge, planned_start_time: '18:00')
        team = create(:team, challenge: challenge, planned_start_time: '18:05')
        team.update(planned_start_time: '18:00')
        expect(team.errors[:planned_start_time]).to eq(['has already been taken'])
      end
    end

    context 'when given a planned_start_time already used in another challenge' do
      it 'allows time to be used' do
        challenge = create(:challenge)
        challenge2 = create(:challenge)
        create(:team, challenge: challenge, planned_start_time: '18:00')
        team = build(:team, challenge: challenge2, planned_start_time: '18:00')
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

  context 'with a team in every group' do
    let(:challenge) { create(:challenge) }
    let!(:teams) do
      groups.map { |group| create(:team, challenge: challenge, group: group) }
            .index_by { |team| team.group.to_sym }
    end

    describe '.scouts_and_guides' do
      it 'returns the scouts and guides teams' do
        expect(Team.scouts_and_guides).to contain_exactly(teams[:scouts], teams[:guides])
      end
    end

    describe '.explorers_and_rangers' do
      it 'returns the explorers and rangers teams' do
        expect(Team.explorers_and_rangers).to contain_exactly(teams[:explorers], teams[:rangers])
      end
    end

    describe '.network_and_leaders' do
      it 'returns the network and leaders teams' do
        expect(Team.network_and_leaders).to contain_exactly(teams[:network], teams[:leaders])
      end
    end
  end

  describe '#visited_numbers' do
    it 'returns the checkpoint numbers' do
      expect(build_stubbed(:team, visited: '1, 5,12').visited_numbers).to eq([1, 5, 12])
    end

    it 'is empty when no checkpoints have been entered' do
      expect(build_stubbed(:team, visited: nil).visited_numbers).to eq([])
      expect(build_stubbed(:team, visited: '').visited_numbers).to eq([])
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
                         .first(3).to_s.tr('[]', '')
    end

    context 'when visited is empty' do
      it 'does not calculate score' do
        team = create(:team, visited: nil)
        team.valid?
        expect(team.score).to eq(nil)
      end
    end

    context 'when visited is not empty' do
      it 'calculates score' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:00'
        )
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end
    end

    context 'when the team does not visit compulsory' do
      it 'disqualifies team' do
        team.update!(
          visited: goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:00'
        )
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(90)
      end
    end

    bonus_attributes = %i[
      bonus_one bonus_two bonus_three bonus_four bonus_five
    ].freeze

    context 'when the team gets a bonus for specific checkpoints' do
      bonus_attributes.each do |bonus|
        it "adds #{bonus} points to their score" do
          specific_checkpoint_bonus = "{ visit: [#{goals}], value: 50}"
          five_hour_challenge.update_attribute(bonus, specific_checkpoint_bonus)
          five_hour_challenge.valid?
          team.update!(
            visited: compulsory + goals,
            actual_start_time: '18:00',
            phone_in_time: '20:30',
            finish_time: '23:00'
          )
          expect(team.disqualified).to eq(false)
          expect(team.score).to eq(190)
        end
      end
    end

    context 'when the team gets a bonus for the number visited' do
      bonus_attributes.each do |bonus|
        it "adds #{bonus} points to their score" do
          total_visited_bonus = '{ visit: 2, value: 50}'
          five_hour_challenge.update_attribute(bonus, total_visited_bonus)
          five_hour_challenge.valid?
          team.update!(
            visited: compulsory + goals,
            actual_start_time: '18:00',
            phone_in_time: '20:30',
            finish_time: '23:00'
          )
          expect(team.disqualified).to eq(false)
          expect(team.score).to eq(190)
        end
      end
    end

    context 'when the team does not phone in' do
      it 'disqualifies team' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          finish_time: '23:00',
          forgot_to_phone_in: true
        )
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(110)
      end
    end

    context 'when the team phones in late' do
      it 'removes some of 30 point bonus (after planned phone in)' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:45',
          finish_time: '23:00'
        )
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(125)
      end
    end

    context 'when the team phones in late' do
      it 'removes some of 30 point bonus (before planned phone in)' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:15',
          finish_time: '23:00'
        )
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(125)
      end
    end

    context 'when the team phones in on time' do
      it 'gives full 30 point bonus' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:00'
        )
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end
    end

    context 'when the team returns late' do
      it 'disqualifies team' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:45'
        )
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(110)
      end
    end

    context 'when the team returns within the 30-minute limit' do
      it 'removes some of 30 point bonus' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:15'
        )
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(125)
      end
    end

    context 'when the team returns on time' do
      it 'gives full 30 point bonus' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '23:00'
        )
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end
    end

    context 'when the team returns early' do
      it 'gives full 30 point bonus' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          finish_time: '22:30'
        )
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end
    end

    context 'when the team drops out' do
      it 'disqualifies team' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:00',
          phone_in_time: '20:30',
          dropped_out: true
        )
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(110)
      end
    end

    context 'when times are 12 or more hours apart' do
      it 'treats a return just after midnight as late, not early' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:50', # expected finish 23:50
          phone_in_time: '21:20',
          finish_time: '00:10'
        )
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(120)
      end

      it 'treats a return just before midnight as early, not late' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '19:10', # expected finish 00:10
          phone_in_time: '21:40',
          finish_time: '23:50'
        )
        expect(team.disqualified).to eq(false)
        expect(team.score).to eq(140)
      end

      it 'disqualifies a return over 30 minutes late across midnight' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '18:50', # expected finish 23:50
          phone_in_time: '21:20',
          finish_time: '00:30'
        )
        expect(team.disqualified).to eq(true)
        expect(team.score).to eq(110)
      end

      it 'handles a phone in either side of midnight' do
        team.update!(
          visited: compulsory + goals,
          actual_start_time: '21:40', # expected phone in 00:10
          phone_in_time: '23:55',
          finish_time: '02:40'
        )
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

    context 'when the team did not visit any checkpoints' do
      it 'scores a team entered as 0' do
        score_team(visited: '0')
        expect(team.reload.score).to eq(60) # 30 to start + 30 for phoning in
        expect(team.visited).to eq('0')
      end

      it 'does not count 0 towards a bonus' do
        five_hour_challenge.update_attribute(:bonus_one, '{ visit: 1, value: 50 }')
        score_team(visited: '0')
        expect(team.score).to eq(60)
      end
    end

    context 'when visited is cleared after scoring' do
      it 'clears the score' do
        score_team(visited: compulsory + goals)
        team.update!(visited: '')
        expect(team.reload.score).to be_nil
      end

      it 'clears an automatic disqualification' do
        score_team(visited: goals) # misses the compulsory checkpoint
        expect(team.disqualified).to eq(true)
        team.update!(visited: '')
        expect(team.reload.disqualified).to eq(false)
      end
    end

    context 'when the cause of a disqualification is corrected' do
      it 'clears it after a late finish time is changed' do
        score_team(visited: compulsory + goals, finish: '23:45')
        expect(team.disqualified).to eq(true)
        team.update!(finish_time: '23:15')
        expect(team.reload.disqualified).to eq(false)
      end

      it 'clears it after a missed compulsory checkpoint is added' do
        score_team(visited: goals)
        expect(team.disqualified).to eq(true)
        score_team(visited: compulsory + goals)
        expect(team.reload.disqualified).to eq(false)
      end
    end

    context 'when the team was disqualified by hand' do
      it 'stays disqualified when it is scored again' do
        team.update!(manually_disqualified: true)
        score_team(visited: compulsory + goals)
        expect(team.reload.disqualified).to eq(true)
      end
    end

    context 'when a time is removed after scoring' do
      before { score_team(visited: compulsory + goals) }

      it 'clears the score, whichever time it is' do
        %i[actual_start_time phone_in_time finish_time].each do |time|
          score_team(visited: compulsory + goals) # puts back the last one removed
          team.update!(time => '')
          expect(team.reload).to have_attributes(score: nil, disqualified: false)
        end
      end

      it 'scores the team again when the time is put back' do
        team.update!(finish_time: '')
        team.update!(finish_time: '23:00')
        expect(team.reload.score).to eq(140)
      end

      it 'keeps scoring a team without a finish time if it dropped out' do
        team.update!(finish_time: '', dropped_out: true)
        expect(team.reload).to have_attributes(score: 110, disqualified: true)
      end
    end

    context 'when a team has a score but never had any visited checkpoints' do
      it 'keeps the score when something else is saved' do
        team.update_columns(score: 75, visited: nil)
        team.update!(name: 'Renamed Team')
        expect(team.reload.score).to eq(75)
      end
    end
  end

  describe '#minutes_late' do
    def minutes_late(start, finish)
      challenge = build_stubbed(:challenge) # 5 hours
      build_stubbed(:team, challenge: challenge, actual_start_time: start, finish_time: finish).minutes_late
    end

    it { expect(minutes_late('18:00', '23:00')).to eq(0) }
    it { expect(minutes_late('18:00', '22:45')).to eq(-15) }
    it { expect(minutes_late('18:00', '23:10')).to eq(10) }

    it 'allows for a late finish after midnight' do
      expect(minutes_late('18:30', '00:10')).to eq(40)
    end

    it 'allows for an early finish before midnight' do
      expect(minutes_late('19:10', '23:50')).to eq(-20)
    end

    it 'goes by the actual start time, not the planned one' do
      team = build_stubbed(:team, planned_start_time: '18:00', actual_start_time: '18:20', finish_time: '23:20')
      expect(team.minutes_late).to eq(0)
    end
  end
end
