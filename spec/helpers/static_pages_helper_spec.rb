require 'rails_helper'

RSpec.describe StaticPagesHelper, type: :helper do
  # results_table uses TeamsHelper's lateness methods, as views do.
  include TeamsHelper

  describe '#group_list' do
    let(:challenge) { create(:challenge) }

    context 'with no teams' do
      it 'returns an empty string' do
        expect(group_list(challenge.teams)).to eq('')
      end
    end

    context 'with two teams' do
      it 'returns two groups separated by an ampersand' do
        create(:team, group: :explorers, challenge: challenge)
        create(:team, group: :scouts, challenge: challenge)

        expect(group_list(challenge.teams)).to eq('Explorers & Scouts')
      end
    end

    context 'with more than two teams' do
      it 'returns a comma list with final separator being an ampersand' do
        create(:team, group: :explorers, challenge: challenge)
        create(:team, group: :scouts, challenge: challenge)
        create(:team, group: :leaders, challenge: challenge)

        expect(group_list(challenge.teams)).to eq('Explorers, Scouts & Leaders')
      end
    end
  end

  describe '#results_table' do
    context 'when teams finished early with no equal scores' do
      it 'returns ordered array of scores' do
        t1 = create(:team, actual_start_time: '18:00', finish_time: '22:59', score: 1)
        t2 = create(:team, actual_start_time: '18:05', finish_time: '23:03', score: 2)
        t3 = create(:team, actual_start_time: '18:10', finish_time: '23:07', score: 3)
        teams = Team.all

        expect(results_table(teams)).to eq(
          [
            { position: '1st', name: t3.name, score: 3, minutes_late: nil },
            { position: '2nd', name: t2.name, score: 2, minutes_late: nil },
            { position: '3rd', name: t1.name, score: 1, minutes_late: nil }
          ]
        )
      end
    end

    context 'when teams finished early with same score and time' do
      it 'returns ordered array of scores with joint position' do
        t1 = create(:team, name: 'Alpha Team', actual_start_time: '18:00', finish_time: '22:59', score: 3)
        t2 = create(:team, name: 'Bravo Team', actual_start_time: '18:05', finish_time: '23:04', score: 3)
        t3 = create(:team, actual_start_time: '18:10', finish_time: '23:09', score: 1)
        teams = Team.all

        expect(results_table(teams)).to eq(
          [
            { position: '1st=', name: t1.name, score: 3, minutes_late: -1 },
            { position: '1st=', name: t2.name, score: 3, minutes_late: -1 },
            { position: '2nd',  name: t3.name, score: 1, minutes_late: nil }
          ]
        )
      end
    end

    context 'when teams finished with same score but different times' do
      it 'returns ordered array of scores with joint position' do
        t1 = create(:team, actual_start_time: '18:00', finish_time: '23:05', score: 3)
        t2 = create(:team, actual_start_time: '18:05', finish_time: '23:11', score: 3)
        t3 = create(:team, actual_start_time: '18:10', finish_time: '23:17', score: 1)
        teams = Team.all

        expect(results_table(teams)).to eq(
          [
            { position: '1st', name: t1.name, score: 3, minutes_late: 5   },
            { position: '2nd', name: t2.name, score: 3, minutes_late: 6   },
            { position: '3rd', name: t3.name, score: 1, minutes_late: nil }
          ]
        )
      end
    end

    context 'when teams finished on time with same score and time' do
      it 'returns ordered array of scores with joint position' do
        t1 = create(:team, actual_start_time: '18:00', finish_time: '23:00', score: 3)
        t2 = create(:team, name: 'Alpha Team', actual_start_time: '18:05', finish_time: '23:05', score: 1)
        t3 = create(:team, name: 'Bravo Team', actual_start_time: '18:10', finish_time: '23:10', score: 1)
        teams = Team.all

        expect(results_table(teams)).to eq(
          [
            { position: '1st',  name: t1.name, score: 3, minutes_late: nil },
            { position: '2nd=', name: t2.name, score: 1, minutes_late: 0   },
            { position: '2nd=', name: t3.name, score: 1, minutes_late: 0   }
          ]
        )
      end
    end

    context 'when teams finished late (within the 30-minute allowance)' do
      it 'returns ordered array of scores with joint position' do
        t1 = create(:team, actual_start_time: '18:00', finish_time: '23:05', score: 3)
        t2 = create(:team, name: 'Alpha Team', actual_start_time: '18:05', finish_time: '23:10', score: 1)
        t3 = create(:team, name: 'Bravo Team', actual_start_time: '18:10', finish_time: '23:15', score: 1)
        teams = Team.all

        expect(results_table(teams)).to eq(
          [
            { position: '1st',  name: t1.name, score: 3, minutes_late: nil },
            { position: '2nd=', name: t2.name, score: 1, minutes_late: 5   },
            { position: '2nd=', name: t3.name, score: 1, minutes_late: 5   }
          ]
        )
      end
    end

    def positions(teams)
      results_table(teams).map { |row| row[:position] }
    end

    context 'when three teams tie on score and time' do
      it 'gives all three the same position' do
        create(:team, actual_start_time: '18:00', finish_time: '23:00', score: 3)
        create(:team, actual_start_time: '18:05', finish_time: '23:05', score: 3)
        create(:team, actual_start_time: '18:10', finish_time: '23:10', score: 3)
        expect(positions(Team.all)).to eq(%w[1st= 1st= 1st=])
      end
    end

    context 'when there are ties in two different scores' do
      it 'gives each pair a joint position' do
        create(:team, actual_start_time: '18:00', finish_time: '23:00', score: 5)
        create(:team, actual_start_time: '18:05', finish_time: '23:05', score: 5)
        create(:team, actual_start_time: '18:10', finish_time: '23:10', score: 2)
        create(:team, actual_start_time: '18:15', finish_time: '23:15', score: 2)
        expect(positions(Team.all)).to eq(%w[1st= 1st= 2nd= 2nd=])
      end
    end

    context 'when only some of the teams on a score tie on time' do
      it 'gives the tied teams a joint position and the next team the next one' do
        create(:team, actual_start_time: '18:00', finish_time: '23:05', score: 3)
        create(:team, actual_start_time: '18:05', finish_time: '23:10', score: 3)
        create(:team, actual_start_time: '18:10', finish_time: '23:30', score: 3)
        expect(positions(Team.all)).to eq(%w[1st= 1st= 2nd])
      end
    end

    context 'when teams tie on score and time' do
      it 'lists them in name order every time' do
        create(:team, name: 'Zulu Scouts', actual_start_time: '18:00', finish_time: '23:00', score: 3)
        create(:team, name: 'Alpha Scouts', actual_start_time: '18:05', finish_time: '23:05', score: 3)
        expect(results_table(Team.all).map { |row| row[:name] }).to eq(['Alpha Scouts', 'Zulu Scouts'])
      end
    end

    context 'when a team has not been scored' do
      it 'lists it last without a position' do
        create(:team, name: 'Unscored Team', score: nil)
        create(:team, name: 'Scored Team', actual_start_time: '18:00', finish_time: '23:00', score: 3)

        expect(results_table(Team.all)).to eq(
          [
            { position: '1st', name: 'Scored Team', score: 3, minutes_late: nil },
            { position: '–', name: 'Unscored Team', score: nil, minutes_late: nil }
          ]
        )
      end
    end
  end

  describe '#format_minutes_late' do
    context 'when minutes is nil' do
      it { expect(format_minutes_late(nil)).to eq('') }
    end

    context 'when a team finishes early' do
      it { expect(format_minutes_late(-5)).to eq('(finished 5 minutes early)') }
      it { expect(format_minutes_late(-1)).to eq('(finished 1 minute early)') }
    end

    context 'when a team finishes on time' do
      it { expect(format_minutes_late(0)).to eq('(finished exactly on time)') }
    end

    context 'when a team finishes late' do
      it { expect(format_minutes_late(5)).to eq('(finished 5 minutes late)') }
      it { expect(format_minutes_late(1)).to eq('(finished 1 minute late)') }
    end
  end
end
