require 'rails_helper'

# Rails logs every request's parameters, so personal details must be filtered out.
RSpec.describe 'Parameter logging', type: :request do
  def logged_parameters
    request.filtered_parameters
  end

  it 'hides login details' do
    post login_path, params: { session: { email: 'a@example.com', password: 'secret' } }
    expect(logged_parameters['session']).to eq('email' => '[FILTERED]', 'password' => '[FILTERED]')
  end

  it "hides users' and members' names" do
    post users_path, params: { user: { name: 'Sam Smith' } }
    expect(logged_parameters['user']['name']).to eq('[FILTERED]')

    post members_path, params: { member: { name: 'Sam Smith' } }
    expect(logged_parameters['member']['name']).to eq('[FILTERED]')
  end

  it 'still shows team names' do
    post teams_path, params: { team: { name: 'Team One' } }
    expect(logged_parameters['team']['name']).to eq('Team One')
  end
end
