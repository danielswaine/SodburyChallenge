require 'rails_helper'

RSpec.describe Member, type: :request do
  let(:user) { create(:user) }
  let(:team) { create(:team) }
  let(:member) { create(:member, team: team) }

  context 'when logged out' do
    let(:login_message) { 'Please log in to manage members.' }

    describe 'new' do
      subject { get new_member_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'edit' do
      subject { get edit_member_path(member) }
      it_behaves_like 'a page requiring login'
    end

    describe 'create' do
      subject { post members_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'update' do
      subject { patch member_path(member) }
      it_behaves_like 'a page requiring login'
    end

    describe 'destroy' do
      subject { delete member_path(member) }
      it_behaves_like 'a page requiring login'
    end
  end

  context 'when logged in' do
    before { sign_in user }

    describe 'new' do
      it 'shows the new member form' do
        get new_member_path, params: { team: team.id }
        expect(response).to show_page('New Member')
        expect(rendered_page).to have_css('form#new_member')
      end

      it 'sends you to choose a team if none is given' do
        get new_member_path
        expect_redirect_with_flash(teams_path, danger: 'Please choose a team first.')
      end
    end

    describe 'edit' do
      it do
        get edit_member_path(member)
        expect(response.body).to include('Edit Member')
      end
    end

    describe 'create' do
      context 'with invalid information' do
        it 'does not create a member' do
          post members_path, params: { member: { name: '', team_id: team.id } }
          expect(Member.count).to eq(0)
          expect(response).to show_page('New Member')
        end

        it 'sends you to choose a team if none is given' do
          post members_path, params: { member: { name: 'John Doe' } }
          expect(Member.count).to eq(0)
          expect_redirect_with_flash(teams_path, danger: 'Please choose a team first.')
        end
      end

      context 'with valid information' do
        it 'creates a member' do
          post members_path, params: { member: { name: 'John Doe', team_id: team.id } }
          expect(Member.count).to eq(1)
          expect_redirect_with_flash(edit_team_path(team), success: 'Member added.')
          expect(response.body).to include('John Doe')
        end
      end
    end

    describe 'update' do
      context 'with invalid information' do
        it 'does not update member' do
          patch member_path(member), params: { member: { name: '' } }
          expect(Member.count).to eq(1)
          expect(response).to show_page('Edit Member')
        end
      end

      context 'with valid information' do
        it 'updates member' do
          patch member_path(member), params: { member: { name: 'New Name' } }
          expect(Member.count).to eq(1)
          expect_redirect_with_flash(edit_team_path(team), success: 'Member updated.')
          expect(response.body).to include('New Name')
        end
      end
    end

    describe 'destroy' do
      it 'destroys member' do
        delete member_path(member)
        expect(Member.count).to eq(0)
        expect_redirect_with_flash(edit_team_path(team), success: 'Member removed.')
      end
    end
  end
end
