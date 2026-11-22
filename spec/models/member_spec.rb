require 'rails_helper'

RSpec.describe Member, type: :model do
  subject { build_stubbed(:member) }

  describe 'associations' do
    it { is_expected.to belong_to(:team).inverse_of(:members) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:team_id) }
  end

  it 'is deleted with its team' do
    member = create(:member)
    expect { member.team.destroy }.to change(Member, :count).by(-1)
  end
end
