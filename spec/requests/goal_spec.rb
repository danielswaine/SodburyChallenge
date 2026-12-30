require 'rails_helper'

RSpec.describe Goal, type: :request do
  let(:user) { create(:user) }
  let(:goal) { create(:goal) }
  let(:spare_checkpoint) { create(:checkpoint) }

  context 'when logged out' do
    let(:login_message) { 'Please log in to manage goals.' }

    describe 'new' do
      subject { get new_goal_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'edit' do
      subject { get edit_goal_path(goal) }
      it_behaves_like 'a page requiring login'
    end

    describe 'create' do
      subject { post goals_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'update' do
      subject { patch goal_path(goal) }
      it_behaves_like 'a page requiring login'
    end

    describe 'destroy' do
      subject { delete goal_path(goal) }
      it_behaves_like 'a page requiring login'
    end
  end

  context 'when logged in' do
    before { sign_in user }

    describe 'new' do
      it 'shows the new goal form' do
        get new_goal_path, params: { challenge: goal.challenge.id }
        expect(response).to show_page('New Goal')
        expect(rendered_page).to have_css('form#new_goal')
      end
    end

    describe 'create' do
      context 'with invalid information' do
        it 'does not create a goal' do
          post goals_path, params: { goal: { points_value: '' } }
          expect(Goal.count).to eq(0)
          expect(response).to show_page('New Goal')
        end

        it 'shows one error for each missing field' do
          post goals_path, params: { goal: { points_value: '' } }
          errors = rendered_page.all('#error_explanation li').map(&:text)
          expect(errors).to contain_exactly(
            'Challenge must exist', 'Checkpoint must exist', "Points value can't be blank"
          )
        end
      end

      context 'with valid information' do
        it 'creates a goal' do
          post goals_path, params: { goal: {
            challenge_id: goal.challenge.id,
            checkpoint_id: spare_checkpoint.id,
            points_value: 55,
            start_point: false,
            compulsory: false
          } }
          expect(Goal.count).to eq(2)
          expect_redirect_with_flash(challenge_path(goal.challenge), success: 'Goal added.')
          expect(response.body).to include('55')
        end
      end
    end

    describe 'edit' do
      it do
        get edit_goal_path(goal)
        expect(response.body).to include('Edit Goal')
      end

      it 'lists the checkpoints by number' do
        goal = create(:goal, checkpoint: create(:checkpoint, number: 30))
        [20, 10].each { |number| create(:checkpoint, number: number) }
        get edit_goal_path(goal)
        numbers = rendered_page.all('#goal_checkpoint_id option').map { |option| option.text[/\d+/].to_i }
        expect(numbers).to eq([10, 20, 30])
      end
    end

    describe 'update' do
      context 'with invalid information' do
        it 'does not update goal' do
          patch goal_path(goal), params: { goal: { points_value: '' } }
          expect(Goal.count).to eq(1)
          expect(response).to show_page('Edit Goal')
        end
      end

      context 'with valid information' do
        it 'updates goal' do
          patch goal_path(goal), params: { goal: { compulsory: true } }
          expect(Goal.count).to eq(1)
          expect_redirect_with_flash(challenge_path(goal.challenge), success: 'Goal updated.')
          expect(response.body).to include('Yes')
        end
      end
    end

    describe 'destroy' do
      it 'destroys goal' do
        delete goal_path(goal)
        expect(Goal.count).to eq(0)
        expect_redirect_with_flash(challenge_path(goal.challenge), success: 'Goal removed.')
      end
    end
  end
end
