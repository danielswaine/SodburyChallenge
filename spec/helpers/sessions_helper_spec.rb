require 'rails_helper'

RSpec.describe SessionsHelper, type: :helper do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }

  describe '#log_in' do
    it 'stores the user id in the session' do
      helper.log_in(user)
      expect(helper.session[:user_id]).to eq(user.id)
    end

    it 'clears everything else in the session except the page to return to' do
      helper.session[:planted] = 'value'
      helper.session[:forwarding_url] = 'http://test.host/teams'
      helper.log_in(user)
      expect(helper.session[:planted]).to be_nil
      expect(helper.session[:forwarding_url]).to eq('http://test.host/teams')
    end
  end

  describe '#current_user' do
    context 'when nobody is logged in' do
      it { expect(helper.current_user).to be_nil }
    end

    context 'when a user is logged in' do
      before { helper.log_in(user) }

      it { expect(helper.current_user).to eq(user) }

      it 'only looks the user up once' do
        helper.current_user
        expect(User).not_to receive(:find_by)
        expect(helper.current_user).to eq(user)
      end
    end

    context 'when the logged in user no longer exists' do
      it 'returns nil' do
        helper.log_in(user)
        user.destroy
        expect(helper.current_user).to be_nil
      end
    end
  end

  describe '#current_user?' do
    before { helper.log_in(user) }

    it { expect(helper.current_user?(user)).to eq(true) }
    it { expect(helper.current_user?(other_user)).to eq(false) }
  end

  describe '#logged_in?' do
    it 'is false when nobody is logged in' do
      expect(helper.logged_in?).to eq(false)
    end

    it 'is true when a user is logged in' do
      helper.log_in(user)
      expect(helper.logged_in?).to eq(true)
    end
  end

  describe '#log_out' do
    before do
      helper.log_in(user)
      helper.current_user
      helper.session[:other] = 'value'
      helper.log_out
    end

    it 'clears the rest of the session' do
      expect(helper.session[:other]).to be_nil
    end

    it 'removes the user id from the session' do
      expect(helper.session[:user_id]).to be_nil
    end

    it 'forgets the current user' do
      expect(helper.current_user).to be_nil
      expect(helper.logged_in?).to eq(false)
    end
  end

  describe '#store_location' do
    it 'stores the requested url for a GET request' do
      helper.store_location
      expect(helper.session[:forwarding_url]).to eq(helper.request.url)
    end

    it 'does not store the url for other requests' do
      helper.request.request_method = 'POST'
      helper.store_location
      expect(helper.session[:forwarding_url]).to be_nil
    end
  end

  # #redirect_back_or needs a controller to redirect, so it's covered in
  # spec/requests/session_spec.rb.
end
