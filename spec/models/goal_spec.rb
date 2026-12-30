require 'rails_helper'

RSpec.describe Goal, type: :model do
  subject { build_stubbed(:goal) }

  describe 'associations' do
    it { is_expected.to belong_to(:challenge) }

    it { is_expected.to belong_to(:checkpoint) }
  end

  describe 'database rules' do
    it { is_expected.to have_db_index(%i[challenge_id checkpoint_id]).unique }
    it { is_expected.to have_db_column(:start_point).with_options(null: false) }
    it { is_expected.to have_db_column(:compulsory).with_options(null: false) }
  end

  describe 'validations' do
    context 'when given a new points value' do
      it do
        should validate_numericality_of(:points_value)
          .is_greater_than_or_equal_to(0)
          .only_integer
          .with_message('must be a non-negative integer')
      end
    end

    context 'when setting goal type' do
      it 'validates that it cannot be a start and compulsory' do
        goal = build_stubbed(:goal, start_point: true, compulsory: true)
        goal.valid?
        expect(goal.errors[:base]).to eq(
          ['A goal cannot be both a start point and compulsory.']
        )
      end
    end

    context 'when validating if a start point already exists' do
      it 'validates that a start point does not already exist' do
        challenge = create(:challenge)
        create(:goal, challenge: challenge, start_point: true)
        new_goal = build_stubbed(:goal, challenge: challenge, start_point: true)
        new_goal.valid?
        expect(new_goal.errors[:start_point]).to eq(
          ['has already been taken']
        )
      end

      it 'allows start point even if one exists on another challenge' do
        old_challenge = create(:challenge)
        create(:goal, challenge: old_challenge, start_point: true)
        new_challenge = create(:challenge)
        new_goal = build_stubbed(:goal, challenge: new_challenge, start_point: true)
        new_goal.valid?
        expect(new_goal.errors[:start_point]).to eq([])
      end
    end

    context 'when validating if checkpoint used before' do
      it 'validates that the goal has not been added previously' do
        challenge = create(:challenge)
        existing = create(:goal, challenge: challenge)
        new_goal = build(:goal, checkpoint_id: existing.checkpoint_id, challenge: challenge)
        new_goal.valid?
        expect(new_goal.errors[:checkpoint_id]).to eq(
          ['already exists on this challenge.']
        )
      end

      it 'allows goal even if used in another challenge' do
        old_challenge = create(:challenge)
        existing = create(:goal, challenge: old_challenge)
        new_challenge = create(:challenge)
        new_goal = build(:goal, checkpoint_id: existing.checkpoint_id, challenge: new_challenge)
        new_goal.valid?
        expect(new_goal.errors[:checkpoint_id]).to eq([])
      end
    end
  end
end
