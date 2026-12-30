require 'rails_helper'
require Rails.root.join('db', 'migrate', '20261230160000_add_manually_disqualified_to_teams')

RSpec.describe AddManuallyDisqualifiedToTeams do
  let(:challenge) { create(:challenge_with_goals_and_team) }
  let(:team) { challenge.teams.first }
  let(:all_checkpoints) { challenge.goals.map { |goal| goal.checkpoint.number }.join(', ') }
  let(:not_compulsory) { challenge.goals.find_by(compulsory: false).checkpoint.number.to_s }

  # Saves a disqualified team that did everything right, apart from any
  # +changes+, then returns whether the migration marks it.
  def marked?(changes = {})
    team.update_columns(
      { disqualified: true, manually_disqualified: false, score: 95, visited: all_checkpoints,
        actual_start_time: '18:00', phone_in_time: '20:30', finish_time: '23:00',
        dropped_out: false, forgot_to_phone_in: false }.merge(changes)
    )
    described_class.new.mark_manual_disqualifications
    team.reload.manually_disqualified
  end

  it 'marks a disqualified team with no automatic reason' do
    expect(marked?).to eq(true)
  end

  it 'marks a disqualified team that was never scored' do
    expect(marked?(visited: nil, score: nil, dropped_out: true)).to eq(true)
  end

  it 'leaves teams that were disqualified automatically' do
    expect(marked?(dropped_out: true)).to eq(false)
    expect(marked?(visited: not_compulsory)).to eq(false)
    expect(marked?(finish_time: '23:30')).to eq(false)
    expect(marked?(forgot_to_phone_in: true)).to eq(false)
  end

  it 'does not change the score or the disqualification' do
    marked?
    expect(team).to have_attributes(score: 95, disqualified: true)
  end
end
