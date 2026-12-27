require 'rails_helper'

RSpec.describe User, type: :request do
  let(:admin) { create(:user, :admin) }
  let(:non_admin) { create(:user) }

  context 'when logged out' do
    let(:login_message) { 'Please log in to manage users.' }

    describe 'index' do
      subject { get users_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'new' do
      subject { get new_user_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'edit' do
      subject { get edit_user_path(non_admin) }
      it_behaves_like 'a page requiring login'
    end

    describe 'create' do
      subject { post users_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'update' do
      subject { patch user_path(non_admin) }
      it_behaves_like 'a page requiring login'
    end

    describe 'destroy' do
      subject { delete user_path(non_admin) }
      it_behaves_like 'a page requiring login'
    end
  end

  context 'when logged in' do
    before { sign_in admin }

    describe 'index' do
      it 'assigns @users' do
        get edit_user_path(non_admin) # Force use of non_admin in this test
        get users_path
        expect(assigns(:users).to_a).to eq([admin, non_admin])
      end
    end

    describe 'new' do
      it 'assigns new user' do
        get new_user_path
        expect(assigns(:user)).to be_a_new(User)
      end
    end

    describe 'create' do
      context 'with invalid information' do
        it 'does not create a user' do
          post users_path, params: { user: { email: '' } }
          expect(User.count).to eq(1)
          expect(response).to render_template(:new)
        end
      end

      context 'with valid information' do
        it 'creates a user' do
          post users_path, params: { user: {
            name: 'John Doe',
            email: 'john@doe.com',
            password: '!@£qsi7vjsdkjf2h@!£!%!12',
            password_confirmation: '!@£qsi7vjsdkjf2h@!£!%!12'
          } }
          expect(User.count).to eq(2)
          expect_redirect_with_flash(
            users_path,
            success: 'John Doe has been added to the Sodbury Challenge app!'
          )
          expect(response.body).to include('John Doe')
        end
      end
    end

    describe 'edit' do
      context 'when editing their own account' do
        it 'is allowed' do
          get edit_user_path(admin)
          expect(response.body).to include('Manage Your Account')
        end
      end

      context 'when editing another account' do
        it 'is not allowed' do
          get edit_user_path(non_admin)
          expect_redirect_with_flash(users_url, danger: 'You can only edit your own account.')
        end
      end
    end

    describe 'update' do
      context 'with invalid information' do
        it 'does not update user' do
          old_email = admin.email
          patch user_path(admin), params: { user: { email: '' } }
          expect(response).to render_template(:edit)
          expect(admin.email).to eq(old_email)
        end
      end

      context 'with valid information' do
        it 'updates user' do
          patch user_path(admin), params: { user: { name: 'John Jones' } }
          expect(User.count).to eq(1)
          expect_redirect_with_flash(users_path, success: 'Account details updated.')
          expect(response.body).to include('John Jones')
        end
      end

      context 'when updating another user\'s account' do
        it 'is not allowed' do
          original_name = non_admin.name
          patch user_path(non_admin), params: { user: { name: 'Test' } }
          expect_redirect_with_flash(users_url, danger: 'You can only edit your own account.')
          expect(response.body).to include(original_name)
        end
      end
    end

    describe 'destroy' do
      context 'when deleting a non-admin' do
        it 'destroys user' do
          old_name = non_admin.name
          delete user_path(non_admin)
          expect(User.count).to eq(1)
          expect_redirect_with_flash(users_path, success: "#{old_name} has been removed.")
        end
      end

      context 'when deleting an admin' do
        it 'is not allowed' do
          second_admin = create(:user, :admin)
          delete user_path(second_admin)
          expect(User.count).to eq(2)
          expect_redirect_with_flash(users_url, danger: 'You cannot remove this user.')
          expect(response.body).to include(second_admin.name)
        end
      end

      context 'when deleting own account' do
        it 'is not allowed' do
          delete user_path(admin)
          expect(User.count).to eq(1)
          expect_redirect_with_flash(users_url, danger: 'You cannot remove yourself.')
          expect(response.body).to include(admin.name)
        end
      end
    end
  end
end
