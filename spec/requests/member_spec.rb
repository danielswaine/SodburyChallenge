require 'rails_helper'

RSpec.describe Member, type: :request do
  let(:user) { create(:user) }
  let(:team) { create(:team) }
  let(:member) { create(:member, team: team) }

  describe 'non-logged in user' do
    let(:login_message) { 'Please log in to manage members.' }

    describe 'get new' do
      subject { get new_member_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'get edit' do
      subject { get edit_member_path(member) }
      it_behaves_like 'a page requiring login'
    end

    describe 'submitting to create action' do
      subject { post members_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'submitting to update action' do
      subject { patch member_path(member) }
      it_behaves_like 'a page requiring login'
    end

    describe 'submitting to destroy action' do
      subject { delete member_path(member) }
      it_behaves_like 'a page requiring login'
    end
  end

  describe 'logged in user' do
    before { sign_in user }

    describe 'new' do
      it 'should assign new member' do
        get new_member_path, { team: team.id }
        expect(assigns(:member)).to be_a_new(Member)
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
        it 'should not create a member' do
          post members_path, { member: { name: '', team_id: team.id } }
          expect(Member.count).to eq(0)
          expect(response).to render_template(:new)
        end
      end

      context 'with valid information' do
        it 'should create a member' do
          post members_path, { member: { name: 'John Doe', team_id: team.id } }
          expect(Member.count).to eq(1)
          expect_redirect_with_flash(edit_team_path(team), success: 'Member added.')
          expect(response.body).to include('John Doe')
        end
      end
    end

    describe 'update' do
      context 'with invalid information' do
        it 'should not update member' do
          patch member_path(member), { member: { name: '' } }
          expect(Member.count).to eq(1)
          expect(response).to render_template(:edit)
        end
      end

      context 'with valid information' do
        it 'should update member' do
          patch member_path(member), { member: { name: 'New Name' } }
          expect(Member.count).to eq(1)
          expect_redirect_with_flash(edit_team_path(team), success: 'Member updated.')
          expect(response.body).to include('New Name')
        end
      end
    end

    describe 'destroy' do
      it 'should destroy member' do
        delete member_path(member)
        expect(Member.count).to eq(0)
        expect_redirect_with_flash(edit_team_path(team), success: 'Member removed.')
      end
    end
  end
end
