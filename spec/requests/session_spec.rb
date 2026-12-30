require 'rails_helper'

RSpec.describe SessionsController, type: :request do
  let(:user) { create(:user) }
  let(:team) { create(:team) }

  def log_in_with(email, password)
    post login_path, params: { session: { email: email, password: password } }
  end

  describe 'new' do
    it 'renders the login page' do
      get login_path
      expect(response).to show_page('Log In')
      expect(response.body).to include('Log In')
    end
  end

  describe 'create' do
    context 'with valid details' do
      it 'logs the user in and redirects to the home page' do
        log_in_with(user.email, user.password)
        expect(session[:user_id]).to eq(user.id)
        expect(response).to redirect_to(root_path)
      end

      it 'ignores the case of the email address' do
        log_in_with(user.email.upcase, user.password)
        expect(session[:user_id]).to eq(user.id)
        expect(response).to redirect_to(root_path)
      end

      it 'logs in a user whose email address has capitals before the @' do
        mixed_case = create(:user, email: 'Mixed.Case@example.com')
        log_in_with('Mixed.Case@example.com', mixed_case.password)
        expect(session[:user_id]).to eq(mixed_case.id)
      end

      it 'ignores spaces around the email address' do
        log_in_with("  #{user.email} ", user.password)
        expect(session[:user_id]).to eq(user.id)
      end
    end

    context 'with a session from before logging in' do
      it 'starts a new session' do
        get teams_path
        old_id = session.id.public_id
        log_in_with(user.email, user.password)
        expect(session.id.public_id).not_to eq(old_id)
      end
    end

    context 'with an incorrect password' do
      before { log_in_with(user.email, 'not the password') }

      it 'does not log the user in' do
        expect(session[:user_id]).to be_nil
      end

      it 're-renders the login page with an error' do
        expect(response).to show_page('Log In')
        expect(response.body).to include('Incorrect email address or password.')
      end

      it 'does not keep the error for the next page' do
        get root_path
        expect(flash[:danger]).to be_nil
      end
    end

    context 'with an unknown email address' do
      it 're-renders the login page with an error' do
        log_in_with('nobody@example.com', 'any password at all')
        expect(session[:user_id]).to be_nil
        expect(response).to show_page('Log In')
        expect(response.body).to include('Incorrect email address or password.')
      end
    end

    context 'without any login details' do
      it 're-renders the login page with an error' do
        post login_path
        expect(response).to show_page('Log In')
        expect(response.body).to include('Incorrect email address or password.')
      end
    end

    context 'when sent to log in from a protected page' do
      it 'redirects back to that page' do
        get teams_path
        expect(response).to redirect_to(login_path)
        log_in_with(user.email, user.password)
        expect(response).to redirect_to(teams_url)
      end

      it 'only redirects back once' do
        get teams_path
        log_in_with(user.email, user.password)
        delete logout_path
        log_in_with(user.email, user.password)
        expect(response).to redirect_to(root_path)
      end
    end

    context 'when sent to log in by a non-GET request' do
      it 'redirects to the home page' do
        patch team_path(team)
        expect(response).to redirect_to(login_path)
        log_in_with(user.email, user.password)
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe 'destroy' do
    context 'when logged in' do
      before do
        sign_in user
        delete logout_path
      end

      it 'logs the user out' do
        expect(session[:user_id]).to be_nil
      end

      it 'redirects to the home page saying the user has logged out' do
        expect_redirect_with_flash(root_url, success: 'You have been logged out.')
      end
    end

    context 'when logged out' do
      it 'redirects to the home page without a message' do
        delete logout_path
        expect(response).to redirect_to(root_url)
        follow_redirect!
        expect(flash[:success]).to be_nil
      end
    end
  end
end
